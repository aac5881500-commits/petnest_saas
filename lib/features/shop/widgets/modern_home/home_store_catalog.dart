import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/store_promotion_model.dart';
import 'package:petnest_saas/core/services/store_product_service.dart';
import 'package:petnest_saas/core/services/store_promotion_service.dart';
import 'package:petnest_saas/core/services/store_settings_service.dart';
import 'package:petnest_saas/core/services/store_stock_helper.dart';
import 'package:petnest_saas/core/services/storefront_access.dart';

/// The home layout needs catalog visibility before it allocates a row or a diary heading.
class HomeStoreCatalog {
  const HomeStoreCatalog({
    this.entitled = false,
    this.hasEntries = false,
    this.featured = const [],
    this.promotions = const [],
    this.settings = const {},
  });

  final bool entitled;
  final bool hasEntries;
  final List<StoreProductModel> featured;
  final List<StorePromotionModel> promotions;
  final Map<String, dynamic> settings;
  bool get hasFeatured =>
      settings['showFeaturedProducts'] != false && featured.isNotEmpty;

  factory HomeStoreCatalog.fromEntries({
    required Map<String, dynamic> settings,
    required Iterable<StoreProductModel> products,
    required Iterable<StorePromotionModel> promotions,
    required DateTime now,
  }) {
    final visible = products.where(
      (product) =>
          product.enabled &&
          product.hasInventoryLink &&
          (settings['hideOutOfStock'] != true ||
              !StoreStockHelper.isOutOfStock(product)),
    );
    final hasBundles =
        settings['showPromoProducts'] != false &&
        promotions.any(
          (promotion) => promotion.isBundle && promotion.isActiveAt(now),
        );
    return HomeStoreCatalog(
      entitled: true,
      hasEntries: visible.isNotEmpty || hasBundles,
      featured: visible.where((item) => item.featured).toList(),
      promotions: promotions.toList(),
      settings: settings,
    );
  }
}

class HomeStoreCatalogBuilder extends StatefulWidget {
  const HomeStoreCatalogBuilder({
    super.key,
    required this.shopId,
    required this.stream,
    required this.builder,
  });

  final String shopId;
  final Stream<Map<String, dynamic>?> stream;
  final Widget Function(
    BuildContext,
    AsyncSnapshot<Map<String, dynamic>?>,
    HomeStoreCatalog,
  )
  builder;

  @override
  State<HomeStoreCatalogBuilder> createState() =>
      _HomeStoreCatalogBuilderState();
}

class _HomeStoreCatalogBuilderState extends State<HomeStoreCatalogBuilder> {
  late final settings = StoreSettingsService.instance.streamSettings(
    widget.shopId,
  );
  late final products = StoreProductService.instance.streamEnabledProducts(
    widget.shopId,
  );
  late final promotions = StorePromotionService.instance
      .streamEnabledPromotions(widget.shopId);

  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
    stream: widget.stream,
    builder: (context, shop) {
      if (!StorefrontAccess.hasEntitlement(shop.data)) {
        return widget.builder(context, shop, const HomeStoreCatalog());
      }
      return StreamBuilder<Map<String, dynamic>>(
        stream: settings,
        builder: (context, settingsSnapshot) {
          final store = settingsSnapshot.data;
          if (store == null ||
              !StorefrontAccess.isStorefrontOpen(
                shop: shop.data,
                settings: store,
              )) {
            return widget.builder(
              context,
              shop,
              const HomeStoreCatalog(entitled: true),
            );
          }
          return StreamBuilder<List<StoreProductModel>>(
            stream: products,
            builder: (context, items) =>
                StreamBuilder<List<StorePromotionModel>>(
                  stream: promotions,
                  builder: (context, offers) => widget.builder(
                    context,
                    shop,
                    HomeStoreCatalog.fromEntries(
                      settings: store,
                      products: items.data ?? const [],
                      promotions: offers.data ?? const [],
                      now: DateTime.now(),
                    ),
                  ),
                ),
          );
        },
      );
    },
  );
}
