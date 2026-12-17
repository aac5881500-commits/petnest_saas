import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_bottom_navigation.dart';

void main() {
  for (final appearance in [
    FrontendNavigationConfig.appearanceAttached,
    FrontendNavigationConfig.appearanceUnderline,
    FrontendNavigationConfig.appearanceDiaryBooking,
    FrontendNavigationConfig.appearanceFloatingPill,
  ]) {
    testWidgets('navigation surface respects inset for $appearance', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(bottom: 34),
            ),
            child: Scaffold(
              bottomNavigationBar: ModernBottomNavigation(
                slots: const [],
                theme: HomeThemeModel.modernDefault,
                selectedId: 'home',
                appearance: appearance,
                surface: FrontendNavigationConfig.surfaceOpaque,
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );
      final attached = find.byKey(
        const ValueKey('attached-navigation-surface'),
      );
      if (ModernBottomNavigation.isFloating(appearance)) {
        expect(attached, findsNothing);
      } else {
        expect(attached, findsOneWidget);
        final rect = tester.getRect(attached);
        expect(rect.bottom, 844);
        expect(rect.width, 390);
        expect(
          rect.height,
          closeTo(ModernBottomNavigation.barHeightFor(appearance) + 34, .01),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
