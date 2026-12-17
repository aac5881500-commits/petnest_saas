import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/pages/shop_frontend_preview_page.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_embedded_scope.dart';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_phone_preview.dart';

void main() {
  for (final width in [320.0, 390.0, 600.0]) {
    testWidgets(
      'fullscreen preview uses actual width $width and returns to existing backend',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ShopFrontendPreviewPage(
                        shopId: 'test',
                        shopCode: '',
                        previewBodyOverride: Builder(
                          builder: (context) => Scaffold(
                            body: SizedBox.expand(
                              key: const ValueKey('actual-frontend'),
                            ),
                            appBar: AppBar(
                              actions: [
                                IconButton(
                                  tooltip: '回店家後台',
                                  icon: const Icon(Icons.dashboard),
                                  onPressed: () =>
                                      ShopDashboardEmbeddedScope.tryExitToDashboard(
                                        context,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('原後台'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('原後台'));
        await tester.pumpAndSettle();
        expect(find.text('前台預覽'), findsNothing);
        expect(find.byType(ShopFrontendPhoneFrame), findsNothing);
        expect(
          tester.getSize(find.byKey(const ValueKey('actual-frontend'))).width,
          width,
        );
        await tester.tap(find.byTooltip('回店家後台'));
        await tester.pumpAndSettle();
        expect(find.text('原後台'), findsOneWidget);
        expect(find.byType(ShopFrontendPreviewPage), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
