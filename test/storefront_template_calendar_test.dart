import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/core/models/home_appearance_preset.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_appearance_editor.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_arrival_preview.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_confirmation_preview.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_service_template_editor.dart';

void main() {
  for (final preset in homeAppearancePresets) {
    testWidgets(
      '${preset.id} uses its suite through the three booking steps and calendar editor',
      (tester) async {
        final suite = preset.suite;
        final shop = suite.shopWrite(preset.id, {});
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookingAppearanceEditor(
                shopId: preset.id,
                shopStream: Stream.value(shop),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final appearances = [
          tester
              .widget<BookingArrivalPreview>(
                find.byType(BookingArrivalPreview, skipOffstage: false),
              )
              .appearance,
          tester
              .widget<BookingServicePreview>(
                find.byType(BookingServicePreview, skipOffstage: false),
              )
              .appearance,
          tester
              .widget<BookingConfirmationPreview>(
                find.byType(BookingConfirmationPreview, skipOffstage: false),
              )
              .appearance,
        ];
        for (final appearance in appearances) {
          expect(appearance.style, suite.bookingStyle);
          expect(appearance.serviceStyle, suite.serviceStyle);
          expect(appearance.suiteColorMode, 'frontend');
        }
        expect(find.text('已調整，與模板不同'), findsNothing);
        expect(find.byKey(const ValueKey('suite-color-custom')), findsNothing);
        await tester.tap(find.text('進階設定'));
        await tester.pumpAndSettle();
        final custom = find.byKey(const ValueKey('suite-color-custom'));
        await tester.ensureVisible(custom);
        await tester.tap(custom);
        await tester.pumpAndSettle();
        expect(find.text('已調整，與模板不同'), findsOneWidget);
        await tester.tap(find.text('恢復模板設定'));
        await tester.pumpAndSettle();
        expect(find.text('已調整，與模板不同'), findsNothing);
        await tester.tap(find.text('日期選擇器'));
        await tester.pumpAndSettle();
        expect(find.text('瀏覽分類'), findsNothing);
        for (final style in BookingPageAppearance.monthCalendarStyles.union(
          BookingPageAppearance.weekCalendarStyles,
        )) {
          expect(
            find.text(BookingPageAppearance.calendarStyles[style]!),
            suite.calendars.contains(style) ? findsWidgets : findsNothing,
            reason: '${preset.id}: $style',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
