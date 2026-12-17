import 'package:petnest_saas/core/widgets/admin_mobile_density.dart';
// 檔案名稱：lib/core/widgets/shop_frontend_theme_scope.dart
// 功能說明：單一上層監聽 shops/{shopId}，解析前台外觀後往下傳。

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/services/shop_service.dart';

class ShopFrontendThemeScope extends StatelessWidget {
  const ShopFrontendThemeScope({
    super.key,
    required this.shopId,
    required this.builder,
    this.applyMaterial = true,
  });

  final String shopId;
  final WidgetBuilder builder;
  final bool applyMaterial;

  Widget _content(ShopFrontendTheme theme) => StorefrontThemeFrame(
    shopId: shopId.trim(),
    theme: theme,
    applyMaterial: applyMaterial && shopId.trim().isNotEmpty,
    child: Builder(builder: builder),
  );

  @override
  Widget build(BuildContext context) {
    final String id = shopId.trim();
    final inherited = context
        .dependOnInheritedWidgetOfExactType<ShopFrontendThemeInherited>();
    if (id.isNotEmpty && inherited?.shopId == id && applyMaterial) {
      return Builder(builder: builder);
    }
    if (id.isEmpty) {
      return _content(ShopFrontendTheme.fallback);
    }
    return StreamBuilder<Map<String, dynamic>?>(
      key: ValueKey<String>(id),
      stream: ShopService.instance.streamShop(id),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<Map<String, dynamic>?> snapshot,
          ) {
            if (snapshot.hasError) {
              if (kDebugMode) {
                debugPrint('SHOP_FRONTEND_THEME_SCOPE: ${snapshot.error}');
              }
              return _content(ShopFrontendTheme.fallback);
            }
            return _content(ShopFrontendTheme.fromShop(snapshot.data));
          },
    );
  }
}

/// Applies the same resolved shop appearance in the editor and public routes.
class StorefrontThemeFrame extends StatelessWidget {
  const StorefrontThemeFrame({
    super.key,
    required this.shopId,
    required this.theme,
    required this.child,
    this.applyMaterial = true,
  });
  final String shopId;
  final ShopFrontendTheme theme;
  final Widget child;
  final bool applyMaterial;
  @override
  Widget build(BuildContext context) {
    final scoped = ShopFrontendThemeInherited(
      shopId: shopId,
      theme: theme,
      child: child,
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: AdminMobileDensity.originalScaler(
          MediaQuery.textScalerOf(context),
        ),
      ),
      child: applyMaterial
          ? Theme(data: theme.toMaterialTheme(Theme.of(context)), child: scoped)
          : scoped,
    );
  }
}

/// Capture the originating shop before adding a route to the navigator overlay.
/// Use an ordinary route for platform destinations (login, member, admin).
MaterialPageRoute<T> storefrontPageRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? shopId,
  HomeThemeModel? home,
  RouteSettings? settings,
  bool fullscreenDialog = false,
}) {
  final scope = context
      .getInheritedWidgetOfExactType<ShopFrontendThemeInherited>();
  final id = shopId ?? scope?.shopId ?? '';
  final sameShop = shopId == null || shopId == scope?.shopId;
  final theme = home != null
      ? ShopFrontendTheme.fromHome(home)
      : sameShop
      ? scope?.theme
      : null;
  return MaterialPageRoute<T>(
    settings: settings,
    fullscreenDialog: fullscreenDialog,
    builder: (routeContext) {
      if (theme != null) {
        return StorefrontThemeFrame(
          shopId: id,
          theme: theme,
          child: Builder(builder: builder),
        );
      }
      if (id.isNotEmpty) {
        return ShopFrontendThemeScope(shopId: id, builder: builder);
      }
      return builder(routeContext);
    },
  );
}
