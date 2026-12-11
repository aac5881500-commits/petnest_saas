import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';
import 'package:petnest_saas/core/services/store_admin_queries.dart';
import 'package:petnest_saas/core/services/store_pricing_service.dart';

StoreProductModel product(
  String id, {
  String category = '',
  int price = 100,
  int? offer,
  String stock = 'in_stock',
  String inventoryId = 'food',
}) => StoreProductModel.fromMap(
  id: id,
  data: {
    'name': id,
    'categoryId': category,
    'categoryNameSnapshot': '舊分類',
    'price': price,
    'inventoryItemId': inventoryId,
    'publicStockStatus': stock,
    'publicSellableQuantity': stock == 'out_of_stock' ? 0 : 5,
    if (offer != null) ...{
      'itemPromotionEnabled': true,
      'itemPromotionType': 'special_price',
      'itemPromotionValue': offer,
    },
  },
);
StoreOrderModel order(
  String id,
  String time, {
  String status = 'paid',
  int total = 100,
}) => StoreOrderModel.fromMap(
  id: id,
  data: {
    'orderCode': id,
    'status': status,
    'createdAt': Timestamp.fromDate(DateTime.parse(time)),
    'totalAmount': total,
    'customerName': '王小明',
    'customerPhone': '0912345678',
    'items': [
      {'productId': 'cat-food', 'productName': '主食罐', 'quantity': 1},
    ],
  },
);

void main() {
  test('以分類最新名稱及中央庫存最新名稱搜尋，並與分類交集', () {
    final item = product('CAT-001', category: 'food');
    expect(
      StoreAdminCatalogQuery.matches(
        item,
        keyword: '新分類',
        category: 'food',
        categoryNames: {'food': '新分類'},
      ),
      isTrue,
    );
    expect(
      StoreAdminCatalogQuery.matches(
        item,
        keyword: '主食罐',
        inventoryNames: {'food': '主食罐'},
      ),
      isTrue,
    );
    expect(StoreAdminCatalogQuery.matches(item, keyword: 'cat-001'), isTrue);
    expect(
      StoreAdminCatalogQuery.matches(
        item,
        keyword: '舊分類',
        categoryNames: {'food': '新分類'},
      ),
      isFalse,
    );
    expect(StoreAdminCatalogQuery.matches(item, category: '__none'), isFalse);
    expect(
      StoreAdminCatalogQuery.matches(product('未分類商品'), category: '__none'),
      isTrue,
    );
  });
  test('依實際優惠售價排序，不把原價當作活動後價格', () {
    final items = [
      product('expensive', price: 300, offer: 50),
      product('regular', price: 100),
    ];
    final prices = {
      for (final item in items)
        item.id: StorePricingService.instance.quoteProduct(
          product: item,
          promotions: [],
        ),
    };
    expect(prices['expensive']!.finalUnitPrice, 50);
    expect(
      StoreAdminCatalogQuery.sort(
        items,
        by: 'priceLow',
        prices: prices,
      ).map((p) => p.id),
      ['expensive', 'regular'],
    );
    expect(
      StoreAdminCatalogQuery.sort(
        items,
        by: 'priceHigh',
        prices: prices,
      ).map((p) => p.id),
      ['regular', 'expensive'],
    );
    expect(items.first.id, 'expensive');
  });
  test('未連庫存與售罄是不同篩選', () {
    final unlinked = product('legacy', inventoryId: '');
    final soldout = product('sold', stock: 'out_of_stock');
    StorePricedLine quote(StoreProductModel p) =>
        StorePricingService.instance.quoteProduct(product: p, promotions: []);
    expect(
      StoreAdminCatalogQuery.statusMatches(
        unlinked,
        'unlinked',
        priced: quote(unlinked),
      ),
      isTrue,
    );
    expect(
      StoreAdminCatalogQuery.statusMatches(
        unlinked,
        'soldout',
        priced: quote(unlinked),
      ),
      isFalse,
    );
    expect(
      StoreAdminCatalogQuery.statusMatches(
        soldout,
        'soldout',
        priced: quote(soldout),
      ),
      isTrue,
    );
  });
  test('今天以台北午夜計算，排除前日與未來訂單', () {
    final now = DateTime.parse('2026-12-10T00:30:00Z');
    expect(
      StoreAdminOrderQuery.matches(
        order('before', '2026-12-09T15:59:59Z'),
        days: 1,
        now: now,
      ),
      isFalse,
    );
    expect(
      StoreAdminOrderQuery.matches(
        order('start', '2026-12-09T16:00:00Z'),
        days: 1,
        now: now,
      ),
      isTrue,
    );
    expect(
      StoreAdminOrderQuery.matches(
        order('end', '2026-12-10T15:59:59Z'),
        days: 1,
        now: now,
      ),
      isTrue,
    );
    expect(
      StoreAdminOrderQuery.matches(
        order('future', '2026-12-10T16:00:00Z'),
        days: 1,
        now: now,
      ),
      isFalse,
    );
  });
  test('工作佇列包括可取貨，排除待付款及已取消', () {
    for (final status in ['paid', 'preparing', 'ready_for_pickup']) {
      expect(
        StoreAdminOrderQuery.matches(
          order('a', '2026-12-10T00:00:00Z', status: status),
          status: 'actionable',
          keyword: '罐',
        ),
        isTrue,
      );
    }
    for (final status in ['cancelled', 'pending_payment', 'completed']) {
      expect(
        StoreAdminOrderQuery.matches(
          order('b', '2026-12-10T00:00:00Z', status: status),
          status: 'actionable',
        ),
        isFalse,
      );
    }
  });
  test('訂單可依最早或金額排序，同時保留電話搜尋', () {
    final items = [
      order('new', '2026-12-10T10:00:00Z'),
      order('old', '2026-12-09T10:00:00Z', total: 300),
    ];
    expect(StoreAdminOrderQuery.sort(items, 'oldest').first.id, 'old');
    expect(StoreAdminOrderQuery.sort(items, 'newest').first.id, 'new');
    expect(StoreAdminOrderQuery.sort(items, 'amountHigh').first.id, 'old');
    expect(
      StoreAdminOrderQuery.matches(items.first, keyword: ' 0912 '),
      isTrue,
    );
    expect(
      StoreAdminOrderQuery.matches(items.first, keyword: '不存在的商品'),
      isFalse,
    );
  });
}
