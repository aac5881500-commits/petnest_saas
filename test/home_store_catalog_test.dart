import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/store_promotion_model.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_store_catalog.dart';

void main() {
  final now = DateTime(2026, 12, 11);
  StoreProductModel product(Map<String, dynamic> data) =>
      StoreProductModel.fromMap(id: 'product', data: data);
  StorePromotionModel offer(Map<String, dynamic> data) =>
      StorePromotionModel.fromMap(
        id: 'offer',
        data: {'type': 'bundle', ...data},
      );
  HomeStoreCatalog catalog({
    List<StoreProductModel> products = const [],
    Map<String, dynamic> settings = const {},
    List<StorePromotionModel> promotions = const [],
  }) => HomeStoreCatalog.fromEntries(
    settings: settings,
    products: products,
    promotions: promotions,
    now: now,
  );

  test(
    'empty, disabled, unlinked, and hidden sold-out products do not add a home section',
    () {
      final entries = catalog(
        settings: {'hideOutOfStock': true},
        products: [
          product({'featured': true}),
          product({'inventoryItemId': 'i', 'enabled': false}),
          product({
            'inventoryItemId': 'i',
            'publicStockStatus': 'out_of_stock',
            'publicSellableQuantity': 0,
          }),
        ],
      );
      expect(entries.hasEntries, isFalse);
      expect(entries.hasFeatured, isFalse);
      expect(catalog().hasEntries, isFalse);
    },
  );

  test(
    'the shop entrance and featured section have separate content gates',
    () {
      final p = product({'inventoryItemId': 'i', 'featured': true});
      expect(catalog(products: [p]).hasFeatured, isTrue);
      final hidden = catalog(
        products: [p],
        settings: {'showFeaturedProducts': false},
      );
      expect(hidden.hasEntries, isTrue);
      expect(hidden.hasFeatured, isFalse);
      final onlyBundle = catalog(promotions: [offer({})]);
      expect(onlyBundle.hasEntries, isTrue);
      expect(onlyBundle.hasFeatured, isFalse);
      expect(
        catalog(
          promotions: [
            offer({'enabled': false}),
          ],
        ).hasEntries,
        isFalse,
      );
      expect(
        catalog(
          promotions: [
            offer({'endAt': now.subtract(const Duration(days: 1))}),
          ],
        ).hasEntries,
        isFalse,
      );
      expect(
        catalog(
          promotions: [offer({})],
          settings: {'showPromoProducts': false},
        ).hasEntries,
        isFalse,
      );
    },
  );
}
