import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/inventory_item_model.dart';
import 'package:petnest_saas/core/models/store_category_model.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/store_promotion_model.dart';
import 'package:petnest_saas/core/services/inventory_service.dart';
import 'package:petnest_saas/core/services/store_category_service.dart';
import 'package:petnest_saas/core/services/store_pricing_service.dart';
import 'package:petnest_saas/core/services/store_product_service.dart';
import 'package:petnest_saas/core/services/store_promotion_service.dart';
import 'package:petnest_saas/core/services/store_admin_queries.dart';
import 'package:petnest_saas/features/shop/pages/store/shop_store_product_form_page.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_admin_product_card.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_catalog_toolbar.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_empty_state.dart';

class ShopStoreProductListPage extends StatefulWidget {
  const ShopStoreProductListPage({
    super.key,
    required this.shopId,
    required this.canManage,
  });
  final String shopId;
  final bool canManage;
  @override
  State<ShopStoreProductListPage> createState() =>
      _ShopStoreProductListPageState();
}

class _ShopStoreProductListPageState extends State<ShopStoreProductListPage> {
  final _search = TextEditingController();
  String _filter = 'all', _category = '', _sort = 'default';
  late Stream<List<StoreProductModel>> _products;
  late Stream<List<StorePromotionModel>> _promotions;
  late Stream<List<StoreCategoryModel>> _categories;
  late Stream<List<InventoryItemModel>> _inventory;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  void _connect() {
    _products = StoreProductService.instance.streamProducts(widget.shopId);
    _promotions = StorePromotionService.instance.streamEnabledPromotions(
      widget.shopId,
    );
    _categories = StoreCategoryService.instance.streamCategories(widget.shopId);
    _inventory = InventoryService.instance.streamItems(widget.shopId);
  }

  @override
  void didUpdateWidget(covariant ShopStoreProductListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shopId != oldWidget.shopId) {
      _connect();
      _reset();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _search.clear();
    _filter = 'all';
    _category = '';
    _sort = 'default';
  });
  void _openForm([StoreProductModel? product]) {
    if (!widget.canManage) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            ShopStoreProductFormPage(shopId: widget.shopId, product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8FB),
    floatingActionButton: widget.canManage
        ? FloatingActionButton.extended(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('新增商品'),
          )
        : null,
    body: StreamBuilder<List<StoreProductModel>>(
      key: ValueKey(widget.shopId),
      stream: _products,
      builder: (context, products) {
        if (products.hasError) {
          return const StoreEmptyState(
            title: '商品讀取失敗',
            subtitle: '請確認網路與商品查看權限，再重新進入賣場。',
            icon: Icons.cloud_off_outlined,
          );
        }
        if (!products.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (products.data!.isEmpty) {
          return StoreEmptyState(
            title: '尚未建立商品',
            subtitle: '先準備中央庫存，再設定商品照片、分類、售價與上架資訊。',
            actionLabel: widget.canManage ? '新增商品' : null,
            onAction: widget.canManage ? () => _openForm() : null,
            icon: Icons.shopping_bag_outlined,
          );
        }
        return StreamBuilder<List<StorePromotionModel>>(
          stream: _promotions,
          builder: (context, promos) => StreamBuilder<List<StoreCategoryModel>>(
            stream: _categories,
            builder: (context, categories) =>
                StreamBuilder<List<InventoryItemModel>>(
                  stream: _inventory,
                  builder: (context, inventory) =>
                      _catalog(products.data!, promos, categories, inventory),
                ),
          ),
        );
      },
    ),
  );

  Widget _catalog(
    List<StoreProductModel> all,
    AsyncSnapshot<List<StorePromotionModel>> promotions,
    AsyncSnapshot<List<StoreCategoryModel>> categories,
    AsyncSnapshot<List<InventoryItemModel>> inventory,
  ) {
    final names = {
      for (final item in categories.data ?? <StoreCategoryModel>[])
        item.id: item.name,
    };
    final inventoryById = {
      for (final item in inventory.data ?? <InventoryItemModel>[])
        item.id: item,
    };
    final inventoryNames = {
      for (final item in inventoryById.values) item.id: item.name,
    };
    final choices = <String, String>{'__none': '未分類', ...names};
    for (final product in all) {
      if (product.categoryId.isNotEmpty) {
        choices.putIfAbsent(
          product.categoryId,
          () => product.categoryNameSnapshot.isEmpty
              ? '未命名分類'
              : product.categoryNameSnapshot,
        );
      }
    }
    if (_category.isNotEmpty) choices.putIfAbsent(_category, () => '已移除分類');
    final now = DateTime.now();
    final prices = {
      for (final product in all)
        product.id: StorePricingService.instance.quoteProduct(
          product: product,
          promotions: promotions.data ?? const [],
          now: now,
        ),
    };
    final searched = all
        .where(
          (product) => StoreAdminCatalogQuery.matches(
            product,
            keyword: _search.text,
            category: _category,
            categoryNames: names,
            inventoryNames: inventoryNames,
          ),
        )
        .toList();
    final counts = {
      for (final filter in StoreAdminCatalogQuery.filters.keys)
        filter: searched
            .where(
              (product) => StoreAdminCatalogQuery.statusMatches(
                product,
                filter,
                priced: prices[product.id]!,
              ),
            )
            .length,
    };
    final rows = StoreAdminCatalogQuery.sort(
      searched.where(
        (product) => StoreAdminCatalogQuery.statusMatches(
          product,
          _filter,
          priced: prices[product.id]!,
        ),
      ),
      by: _sort,
      prices: prices,
    );
    return Column(
      children: [
        StoreCatalogToolbar(
          search: _search,
          category: _category,
          sort: _sort,
          filter: _filter,
          categories: choices,
          counts: counts,
          shown: rows.length,
          total: all.length,
          onSearch: (_) => setState(() {}),
          onCategory: (value) => setState(() => _category = value),
          onSort: (value) => setState(() => _sort = value),
          onFilter: (value) => setState(() => _filter = value),
          onReset: _reset,
        ),
        if (promotions.hasError || categories.hasError || inventory.hasError)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              '部分分類、促銷或庫存資料讀取失敗，目前資訊可能不完整，請重新進入後確認。',
              style: TextStyle(color: Colors.deepOrange),
            ),
          ),
        Expanded(
          child: rows.isEmpty
              ? StoreEmptyState(
                  title: '沒有符合的商品',
                  subtitle: '可重設搜尋、分類與狀態，重新查看全部商品。',
                  actionLabel: '重設條件',
                  onAction: _reset,
                  icon: Icons.search_off_outlined,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = rows[index];
                    return StoreAdminProductCard(
                      product: product,
                      inventoryItem: inventoryById[product.inventoryItemId],
                      categoryName:
                          names[product.categoryId] ??
                          product.categoryNameSnapshot,
                      priced: prices[product.id],
                      onTap: () => _openForm(product),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
