import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_charge_breakdown.dart';
import 'package:petnest_saas/core/widgets/booking_charge_summary.dart';

Map<String, dynamic> order() => {
  'bookingCode': 'TEST',
  'nights': 2,
  'basePrice': 500,
  'roomSubtotal': 1200,
  'extraPetCount': 1,
  'extraPetPrice': 100,
  'extraPetTotal': 200,
  'quotedTotalPrice': 2600,
  'manualAdjust': 800,
  'pets': [
    {'petId': 'a', 'name': '布丁'},
    {'petId': 'b', 'name': '喵喵'},
  ],
  'addons': [
    {'name': '提早入住', 'price': 400},
    {'name': '延後退房', 'price': 400},
    {'name': '迎賓點心', 'price': 100},
    {'name': '專屬照護', 'price': 200, 'count': 2, 'total': 400},
    {'name': '陪玩', 'price': 50, 'count': 2, 'total': 100},
  ],
  'medication': {
    'state': 'confirmed',
    'advanceAmount': 900,
    'finalized': true,
    'finalAmount': 200,
    'setting': {'paymentTiming': 'advance', 'price': 50},
    'finalQuote': {'units': 4},
    'request': {
      'medicines': [
        {'petId': 'a', 'name': '藥A', 'type': 'oral', 'dose': '1顆'},
      ],
    },
  },
  'extraCharges': [
    {'id': 'medication', 'amount': 200},
  ],
};
void main() {
  test('實際來源住宿小計含多貓，預列900不再加總', () {
    final data = BookingChargeBreakdown(order());
    expect(data.lodging, 1200);
    expect(data.lodgingLines.first.amount, 1000);
    expect(data.lodgingLines[1].amount, 200);
    expect(data.lodgingLines[1].detail, 'NT\$ 100 × 1 隻 × 2 晚');
    expect(data.lodgingLines.first.detail, 'NT\$ 500 × 2 晚');
    expect(data.services, 1400);
    expect(data.medication, 200);
    expect(data.subtotal, 2800);
    expect(data.total, 3600);
    expect(data.unexplainedDifference, 0);
  });
  test('活動優惠券點數皆各自列示，特殊日加價不重複', () {
    final b = order()
      ..['roomSubtotal'] = 1500
      ..['specialDateSurchargeAmount'] = 300
      ..['discountAmount'] = 100
      ..['couponDiscountAmount'] = 50
      ..['pointAmount'] = 20
      ..['quotedTotalPrice'] = 2730;
    final data = BookingChargeBreakdown(b);
    expect(data.lodgingLines.first.amount, 1000);
    expect(data.discountLines.length, 3);
    expect(data.discount, -170);
    expect(data.total, 3730);
    expect(data.unexplainedDifference, 0);
  });
  test('預約先收未結算用900，額外服務與超時另有名稱', () {
    final b = order();
    (b['medication'] as Map)['finalized'] = false;
    b['extraCharges'] = [
      {'title': '清潔服務', 'amount': 100},
    ];
    b['overtimeAmount'] = 50;
    final data = BookingChargeBreakdown(b);
    expect(data.medication, 900);
    expect(data.services, 1550);
    expect(data.serviceLines.last.label, '超時費用');
    expect(data.unexplainedDifference, 0);
  });
  for (final width in [390.0, 1200.0]) {
    testWidgets('三區先顯示摘要，展開才見清單 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingChargeSummary(booking: order()),
            ),
          ),
        ),
      );
      expect(find.text('住宿費用'), findsOneWidget);
      expect(find.text('房費'), findsNothing);
      expect(find.text('提早入住'), findsNothing);
      expect(find.text('布丁・藥A'), findsNothing);
      expect(find.text('NT\$ 3600'), findsOneWidget);
      await tester.tap(find.text('住宿費用'));
      await tester.pumpAndSettle();
      expect(find.text('房費'), findsOneWidget);
      expect(find.text('NT\$ 1000'), findsOneWidget);
      await tester.ensureVisible(find.text('用藥費用'));
      await tester.tap(find.text('用藥費用'));
      await tester.pumpAndSettle();
      expect(find.text('布丁・藥A'), findsOneWidget);
      expect(find.text('4 個計費單位 × NT\$ 50'), findsOneWidget);
      expect(find.text('−NT\$ 700'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('舊訂單缺原始房費不顯示虛構差額或免費房價', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookingChargeSummary(
              booking: {
                'totalPrice': 4000,
                'discountAmount': 500,
                'pointAmount': 500,
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('明細未保存'), findsOneWidget);
    expect(find.text('NT\$ 5000'), findsNothing);
    expect(find.text('NT\$ 4000'), findsOneWidget);
    expect(find.textContaining('原始費用明細未完整保存'), findsOneWidget);
  });
  test('服務清單保留單價、指定寵物與原訂日期時段', () {
    final b = order();
    (b['addons'] as List).last['selections'] = [
      {
        'petId': 'a',
        'petName': '布丁',
        'dates': [
          {
            'date': '2026-12-06',
            'slotLabels': ['21:00'],
          },
        ],
      },
    ];
    final line = BookingChargeBreakdown(b).serviceLines.last;
    expect(line.detail, contains('單價 NT\$ 50 × 2'));
    expect(line.detail, contains('布丁・2026-12-06 21:00'));
  });
  testWidgets('店主可從用藥摘要直接開既有明細入口', (tester) async {
    int opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookingChargeSummary(
              booking: order(),
              onViewMedication: () => opened++,
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('用藥費用'));
    await tester.tap(find.text('用藥費用'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查看用藥安排與紀錄'));
    await tester.tap(find.text('查看用藥安排與紀錄'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });
}
