import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/medication/medication_arrangement_tabs.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';

void main() {
  for (final size in [
    const Size(390, 700),
    const Size(860, 780),
    const Size(390, 420),
  ]) {
    testWidgets('用藥摘要固定與三分頁可切換 $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MedicationArrangementTabs(
              medication: {
                'finalized': true,
                'finalAmount': 200,
                'advanceAmount': 900,
              },
              earlyCheckout: true,
              records: Text('執行內容'),
              arrangement: Text('藥品安排內容'),
              fees: Text('完整試算內容'),
            ),
          ),
        ),
      );
      expect(find.text('NT\$ 200'), findsOneWidget);
      expect(find.text('執行內容'), findsOneWidget);
      expect(find.text('完整試算內容'), findsNothing);
      await tester.tap(find.text('用藥安排'));
      await tester.pumpAndSettle();
      expect(find.text('藥品安排內容'), findsOneWidget);
      await tester.tap(find.text('費用明細'));
      await tester.pumpAndSettle();
      expect(find.text('完整試算內容'), findsOneWidget);
      expect(find.text('NT\$ 200'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('唯讀用藥視窗接入原執行紀錄與費用，無巢狀大摘要', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 640,
            child: BookingMedicationPanel(
              bookingId: 'b',
              staff: true,
              canManage: false,
              tabbedDetails: true,
              booking: {
                'status': 'checked_out',
                'quotedTotalPrice': 2600,
                'paidAmount': 3500,
                'manualAdjust': 800,
                'earlyCheckoutPreparedAt': '2026-12-05T14:59:00Z',
                'pets': [
                  {'petId': 'p', 'name': '布丁'},
                ],
                'medication': {
                  'state': 'confirmed',
                  'finalized': true,
                  'finalAmount': 200,
                  'advanceAmount': 900,
                  'setting': {'mode': 'visit', 'price': 50},
                  'estimate': {'amount': 900},
                  'request': {
                    'careStart': '2026-12-05T09:00:00+08:00',
                    'careEnd': '2026-12-07T21:00:00+08:00',
                    'medicines': [
                      {
                        'id': 'm',
                        'petId': 'p',
                        'name': '藥A',
                        'dose': '1顆',
                        'type': 'oral',
                        'schedule': 'fixed',
                        'times': ['09:00'],
                      },
                    ],
                  },
                  'tasks': [
                    {
                      'id': 't',
                      'petId': 'p',
                      'medicineIds': ['m'],
                      'result': 'skipped',
                      'finished': true,
                      'scheduledAt': '2026-12-06T09:00:00+08:00',
                      'earlyCheckout': true,
                    },
                  ],
                },
              },
            ),
          ),
        ),
      ),
    );
    expect(find.byType(MedicationArrangementTabs), findsOneWidget);
    expect(find.text('費用明細'), findsOneWidget);
    expect(find.textContaining('整張訂單試算'), findsNothing);
    await tester.tap(find.text('費用明細'));
    await tester.pumpAndSettle();
    expect(find.textContaining('整張訂單試算'), findsOneWidget);
    expect(find.text('確認用藥費並帶入退房結算'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
