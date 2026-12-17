import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/widgets/admin_mobile_density.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';

void main() {
  for (final width in [390.0, 1200.0]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets(
        'admin density $width / $scale preserves system and frontend sizes',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          double? admin, nested, frontend;
          bool? dense;
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 900),
                  textScaler: TextScaler.linear(scale),
                ),
                child: AdminMobileDensity(
                  child: Builder(
                    builder: (context) {
                      admin = MediaQuery.textScalerOf(context).scale(16);
                      dense = Theme.of(context).inputDecorationTheme.isDense;
                      return Column(
                        children: [
                          AdminMobileDensity(
                            child: Builder(
                              builder: (context) {
                                nested = MediaQuery.textScalerOf(
                                  context,
                                ).scale(16);
                                return const Text('後台');
                              },
                            ),
                          ),
                          StorefrontThemeFrame(
                            shopId: 'preview',
                            theme: ShopFrontendTheme.fallback,
                            child: Builder(
                              builder: (context) {
                                frontend = MediaQuery.textScalerOf(
                                  context,
                                ).scale(16);
                                return const Text('前台');
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          );
          expect(admin, closeTo(16 * scale * (width < 700 ? .9 : 1), .001));
          expect(nested, admin);
          expect(frontend, closeTo(16 * scale, .001));
          if (width < 700) expect(dense, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
