import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_medication_task.dart';
import 'package:petnest_saas/core/widgets/booking_care_activity.dart';

Map<String, dynamic> fixture() => {
  'status': 'pending',
  'startDate': '2026-11-25',
  'endDate': '2026-11-27',
  'pets': [
    {'petId': 'p1', 'name': '小布'},
  ],
  'medication': {
    'state': 'pending_shop',
    'request': {
      'preferences': [
        {
          'petId': 'p1',
          'name': '藥品不是寵物名',
          'types': ['oral'],
          'dates': [
            {
              'date': '2026-11-25',
              'times': ['09:00', '11:00', '25:00'],
            },
            {
              'date': '2026-11-26',
              'times': ['09:00'],
              'included': false,
            },
          ],
        },
        {
          'petId': 'p1',
          'types': ['eye'],
          'dates': [
            {
              'date': '2026-11-25',
              'times': ['09:00'],
            },
          ],
        },
      ],
    },
    'tasks': <Map<String, dynamic>>[],
  },
};

void main() {
  test('需求只供客戶預覽，同寵物同時段合併，忽略無效與排除時段', () {
    final b = fixture();
    expect(BookingMedicationTask.fromBooking(b), isEmpty);
    final rows = BookingMedicationTask.fromBooking(b, includeRequested: true);
    expect(rows, hasLength(2));
    expect(rows.first.pet, '小布');
    expect(rows.first.types, '口服藥、點眼藥');
    expect(rows.first.reviewLabel, '待店家核對');
    expect(
      rows.every((r) => r.pending && r.actualAt == null && !r.finished),
      isTrue,
    );
    expect(BookingMedicationTask.canRecord(b), isFalse);
    for (final state in ['declined', 'cancelled', 'confirmed']) {
      (b['medication'] as Map)['state'] = state;
      expect(
        BookingMedicationTask.fromBooking(b, includeRequested: true),
        isEmpty,
      );
    }
  });
  testWidgets('客戶先看需求，核對完成後同畫面更新最新時段且沒有舊預覽重複', (tester) async {
    final b = fixture();
    Future<void> show() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingCareActivity(
                bookingId: 'b',
                booking: b,
                dateKey: '2026-11-25',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show();
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('11:00'), findsOneWidget);
    expect(find.text('待店家核對'), findsNWidgets(2));
    expect(find.text('用藥 2'), findsOneWidget);
    expect(find.text('填寫結果'), findsNothing);
    expect(find.text('0 / 2 項已記錄'), findsOneWidget);
    final m = b['medication'] as Map;
    m['state'] = 'confirmed';
    (m['request'] as Map)['medicines'] = [
      {'id': 'm', 'type': 'oral'},
    ];
    m['tasks'] = [
      {
        'id': 'real-task',
        'petId': 'p1',
        'medicineIds': ['m'],
        'scheduledAt': '2026-11-25T10:30:00+08:00',
        'result': 'pending',
      },
    ];
    await show();
    expect(find.text('10:30'), findsOneWidget);
    expect(find.text('09:00'), findsNothing);
    expect(find.text('11:00'), findsNothing);
    expect(find.text('待店家核對'), findsNothing);
    expect(find.text('用藥 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('已記錄專頁不把待核對需求當成回報', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingCareActivity(
            bookingId: 'b',
            booking: fixture(),
            recordedOnly: true,
          ),
        ),
      ),
    );
    expect(find.text('09:00'), findsNothing);
    expect(find.text('待店家核對'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
