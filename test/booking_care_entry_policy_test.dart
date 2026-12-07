import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_care_entry_policy.dart';
import 'package:petnest_saas/features/medication/booking_care_policy_settings.dart';

void main() {
  test(
    'past daily reports remain writable during a stay; future dates wait until their day',
    () {
      const policy = BookingCareEntryPolicy();
      expect(
        policy.canFillDailyReport(
          DateTime(2026, 12, 1),
          today: DateTime(2026, 12, 2),
        ),
        isTrue,
      );
      expect(
        policy.canFillDailyReport(
          DateTime(2026, 12, 2),
          today: DateTime(2026, 12, 2),
        ),
        isTrue,
      );
      expect(
        policy.canFillDailyReport(
          DateTime(2026, 12, 3),
          today: DateTime(2026, 12, 2),
        ),
        isFalse,
      );
      expect(
        BookingCareEntryPolicy.fromBooking({
          'careEntryPolicy': {'dailyReportSameDay': true},
        }).canFillDailyReport(
          DateTime(2026, 12, 1),
          today: DateTime(2026, 12, 2),
        ),
        isTrue,
      );
    },
  );

  test(
    'old disabled one-hour flags are ignored while daily report choice remains',
    () {
      final p = BookingCareEntryPolicy.fromBooking({
        'careEntryPolicy': {
          'medicationOneHour': false,
          'serviceOneHour': false,
          'dailyReportSameDay': false,
        },
      });
      expect(p.medicationOneHour, true);
      expect(p.serviceOneHour, true);
      expect(p.dailyReportSameDay, false);
    },
  );
  testWidgets(
    'only daily report switch remains and saving normalizes old hour flags',
    (tester) async {
      Map<String, bool>? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingCarePolicyButton(
              bookingId: 'b',
              booking: const {},
              loadOverride: () async => (
                policy: const BookingCareEntryPolicy(
                  medicationOneHour: false,
                  serviceOneHour: false,
                  revision: 4,
                ),
                canEdit: true,
              ),
              saveOverride: (p, r) async {
                saved = p;
                expect(r, 4);
              },
            ),
          ),
        ),
      );
      await tester.tap(
        find.byKey(const ValueKey('booking-care-policy-settings')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SwitchListTile), findsOneWidget);
      expect(find.text('用藥與定時照護：提前 1 小時開放'), findsOneWidget);
      await tester.tap(find.text('每日回報限制提前填寫'));
      await tester.pump();
      await tester.tap(find.text('儲存設定'));
      await tester.pumpAndSettle();
      expect(saved, {
        'medicationOneHour': true,
        'serviceOneHour': true,
        'dailyReportSameDay': false,
      });
    },
  );
  testWidgets('read-only staff still cannot change remaining switch', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingCarePolicyButton(
            bookingId: 'b',
            booking: const {},
            loadOverride: () async =>
                (policy: const BookingCareEntryPolicy(), canEdit: false),
          ),
        ),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey('booking-care-policy-settings')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
  });
}
