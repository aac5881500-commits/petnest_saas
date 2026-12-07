import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_medication_fees.dart';

void main() {
  for (final width in [390.0, 1000.0]) {
    testWidgets('店主明確看到訂單預約先收與扣回差額 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdminBookingMedicationFees(
                inFinance: true,
                booking: {
                  'status': 'checked_out',
                  'medication': {
                    'setting': {'paymentTiming': 'advance'},
                    'state': 'confirmed',
                    'advanceAmount': 900,
                    'estimate': {'amount': 900},
                    'finalized': true,
                    'finalAmount': 200,
                  },
                },
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('收款方式：預約先收預估用藥費'), findsOneWidget);
      expect(find.text('原已含於訂單的用藥費'), findsOneWidget);
      expect(find.text('最終用藥費（已含總額）'), findsOneWidget);
      expect(find.text('已扣回整筆應收'), findsOneWidget);
      expect(find.text('NT\$ 700'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
