import 'package:petnest_saas/core/constants/store_constants.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';
import 'package:petnest_saas/core/services/store_pricing_service.dart';
import 'package:petnest_saas/core/services/store_stock_helper.dart';
import 'package:petnest_saas/core/services/store_pickup_workflow.dart';

class StoreAdminCatalogQuery {
  static const filters = {
    'all': '全部',
    'enabled': '上架中',
    'disabled': '未上架',
    'featured': '精選',
    'promo': '活動中',
    'low': '低庫存',
    'soldout': '售罄',
    'unlinked': '未連庫存',
  };
  static bool matches(
    StoreProductModel product, {
    String keyword = '',
    String category = '',
    Map<String, String> categoryNames = const {},
    Map<String, String> inventoryNames = const {},
  }) {
    final key = keyword.trim().toLowerCase();
    return (category.isEmpty ||
            (category == '__none'
                ? product.categoryId.isEmpty
                : product.categoryId == category)) &&
        (key.isEmpty ||
            [
              product.name,
              product.id,
              categoryNames[product.categoryId] ?? product.categoryNameSnapshot,
              inventoryNames[product.inventoryItemId] ??
                  product.inventoryItemNameSnapshot,
            ].any((value) => value.toLowerCase().contains(key)));
  }

  static bool statusMatches(
    StoreProductModel product,
    String filter, {
    required StorePricedLine priced,
  }) => switch (filter) {
    'enabled' => product.enabled,
    'disabled' => !product.enabled,
    'featured' => product.featured,
    'promo' => priced.hasOffer,
    'low' => StoreStockHelper.adminStatusLabel(product) == '低庫存',
    'soldout' => StoreStockHelper.adminStatusLabel(product) == '售罄',
    'unlinked' => !product.hasInventoryLink,
    _ => true,
  };
  static List<StoreProductModel> sort(
    Iterable<StoreProductModel> products, {
    required String by,
    required Map<String, StorePricedLine> prices,
  }) {
    final rows = products.toList();
    rows.sort((a, b) {
      final comparison = switch (by) {
        'name' => a.name.compareTo(b.name),
        'priceLow' => prices[a.id]!.finalUnitPrice.compareTo(
          prices[b.id]!.finalUnitPrice,
        ),
        'priceHigh' => prices[b.id]!.finalUnitPrice.compareTo(
          prices[a.id]!.finalUnitPrice,
        ),
        'updated' => b.updatedAt.compareTo(a.updatedAt),
        _ => a.sortOrder.compareTo(b.sortOrder),
      };
      if (comparison != 0) return comparison;
      final name = a.name.compareTo(b.name);
      return name != 0 ? name : a.id.compareTo(b.id);
    });
    return rows;
  }
}

class StoreAdminOrderQuery {
  static const actionable = {
    StoreConstants.statusPaid,
    StoreConstants.statusPreparing,
    StoreConstants.statusReadyForPickup,
  };
  static bool matches(
    StoreOrderModel order, {
    String keyword = '',
    String status = 'all',
    int days = 0,
    DateTime? now,
  }) {
    final at = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 8));
    final midnight = DateTime.utc(
      at.year,
      at.month,
      at.day,
    ).subtract(const Duration(hours: 8));
    final start = midnight.subtract(Duration(days: days > 0 ? days - 1 : 0));
    final end = midnight.add(const Duration(days: 1));
    final key = keyword.trim().toLowerCase();
    final matchesStatus = switch (status) {
      'all' => true,
      'actionable' => actionable.contains(order.status),
      'pickupAttention' => StorePickupWorkflow.needsAttention(order, now: now),
      _ => order.status == status,
    };
    return matchesStatus &&
        (days == 0 ||
            (!order.createdAt.isBefore(start) &&
                order.createdAt.isBefore(end))) &&
        (key.isEmpty ||
            [
              order.orderCode,
              order.customerName,
              order.customerPhone,
              ...order.items.map((item) => item.productName),
            ].any((value) => value.toLowerCase().contains(key)));
  }

  static List<StoreOrderModel> sort(
    Iterable<StoreOrderModel> orders,
    String by,
  ) {
    final rows = orders.toList();
    rows.sort((a, b) {
      final order = switch (by) {
        'oldest' => a.createdAt.compareTo(b.createdAt),
        'amountHigh' => b.totalAmount.compareTo(a.totalAmount),
        'pickupLongest' => _pickupCompare(a, b),
        _ => b.createdAt.compareTo(a.createdAt),
      };
      if (order != 0) return order;
      final time = b.createdAt.compareTo(a.createdAt);
      return time != 0 ? time : a.id.compareTo(b.id);
    });
    return rows;
  }

  static int _pickupCompare(StoreOrderModel a, StoreOrderModel b) {
    DateTime? ready(StoreOrderModel order) =>
        order.status == StoreConstants.statusReadyForPickup
        ? order.readyForPickupAt
        : null;
    final left = ready(a), right = ready(b);
    if (left == null) return right == null ? 0 : 1;
    if (right == null) return -1;
    return left.compareTo(right);
  }
}
