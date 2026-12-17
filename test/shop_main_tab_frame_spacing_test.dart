import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/shop_menu_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/shop_main_tab_frame.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_bottom_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  setUpAll(() async => Firebase.initializeApp());
  testWidgets('手機分頁只避開實際底欄，內層SafeArea不重複留下整塊空白', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final appearance in [
      FrontendNavigationConfig.appearanceDiaryBooking,
      FrontendNavigationConfig.appearanceAttached,
      FrontendNavigationConfig.appearanceFloatingPill,
    ]) {
      for (final safeBottom in [0.0, 34.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(390, 844),
                padding: EdgeInsets.only(bottom: safeBottom),
              ),
              child: ShopMainTabFrame(
                selectedId: 'booking',
                slots: const [],
                navigation: FrontendNavigationConfig.fromMap({
                  'bottomNavigationAppearance': appearance,
                }),
                shop: const {},
                theme: HomeThemeModel.modernDefault,
                shopId: 's',
                canOpenAdmin: true,
                previewOnly: true,
                isEmbeddedAdminPreview: false,
                onSelect: (_) {},
                onPlatform: () {},
                onAdmin: () {},
                child: Scaffold(
                  body: Column(
                    children: [
                      const Expanded(child: SizedBox()),
                      SafeArea(
                        top: false,
                        child: SizedBox(
                          key: const Key('next-button'),
                          height: 48,
                          width: double.infinity,
                          child: const Text('下一步'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ShopMenuButton), findsNothing);
        final bottom = tester
            .getBottomLeft(find.byKey(const Key('next-button')))
            .dy;
        final reserved = 844 - bottom;
        expect(
          reserved,
          closeTo(ModernBottomNavigation.slotHeight(appearance, safeBottom), 1),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
