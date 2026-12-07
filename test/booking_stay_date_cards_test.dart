import 'package:petnest_saas/features/admin/widgets/booking_order_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/booking_stay_date_cards.dart';

void main() {
  testWidgets(
    'compact order list uses the same pair of date reminders on phone and desktop',
    (tester) async {
      for (final width in [320.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookingOrderCard(
                bookingId: 'booking1',
                compact: true,
                onTap: () {},
                data: {
                  'status': 'checked_in',
                  'startDate': DateTime(2026, 12, 1),
                  'endDate': DateTime(2026, 12, 3),
                  'roomName': 'A01',
                  'customerName': '王小明',
                  'pets': [
                    {'name': '小米'},
                  ],
                },
              ),
            ),
          ),
        );
        expect(
          find.byKey(const ValueKey('booking-stay-arrival-card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('booking-stay-departure-card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
  for (final date in [1, 2, 3]) {
    testWidgets(
      'two date cards highlight only corresponding Taiwan day $date',
      (tester) async {
        tester.view.physicalSize = const Size(320, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookingStayDateCards(
                startLabel: '2026-12-01',
                endLabel: '2026-12-03',
                start: DateTime.utc(2026, 11, 30, 16),
                end: DateTime.utc(2026, 12, 2, 16),
                today: DateTime(2026, 12, date),
                startTime: '09:00–09:59',
                endTime: '21:01–22:00',
              ),
            ),
          ),
        );
        Color? fill(String key) =>
            (tester.widget<Container>(find.byKey(ValueKey(key))).decoration
                    as BoxDecoration)
                .color;
        expect(
          fill('booking-stay-arrival-card'),
          date == 1 ? const Color(0xFFEDF5E9) : const Color(0xFFF1F6ED),
        );
        expect(
          fill('booking-stay-departure-card'),
          date == 3 ? const Color(0xFFFFEEE1) : const Color(0xFFFFF1E7),
        );
        expect(find.text('今日入住'), findsNothing);
        expect(find.text('今日退房'), findsNothing);
        expect(find.text('09:00–09:59'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
