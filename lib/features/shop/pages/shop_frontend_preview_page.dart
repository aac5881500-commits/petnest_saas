// 檔案名稱：lib/features/shop/pages/shop_frontend_preview_page.dart
// 功能說明：手機／窄螢幕後台開啟的全螢幕前台預覽，重用既有前台 root。

import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_embedded_scope.dart';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_preview_frame.dart';

class ShopFrontendPreviewPage extends StatelessWidget {
  const ShopFrontendPreviewPage({
    super.key,
    required this.shopId,
    required this.shopCode,
    this.previewBodyOverride,
  });

  final String shopId;
  final String shopCode;

  @visibleForTesting
  final Widget? previewBodyOverride;

  static Future<void> open(
    BuildContext context, {
    required String shopId,
    required String shopCode,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ShopFrontendPreviewPage(shopId: shopId, shopCode: shopCode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void closePreview() => Navigator.of(context).pop();
    return Scaffold(
      backgroundColor: Colors.white,
      body: ShopDashboardEmbeddedScope(
        onExitEmbedded: closePreview,
        child: HeroControllerScope.none(
          child: Navigator(
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => ShopFrontendPreviewFrame.liveRoot(
                shopId: shopId,
                onClose: closePreview,
                override: previewBodyOverride,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
