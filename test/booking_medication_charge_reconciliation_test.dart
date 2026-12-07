import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_medication_charge_reconciliation.dart';

void main() {
  for (final width in [390.0, 1000.0]) {
    testWidgets('預列900以最終200取代，差額扣回後整筆仍待補100 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BookingMedicationChargeReconciliation(
              booking: {
                'quotedTotalPrice': 2600,
                'paidAmount': 3500,
                'manualAdjust': 800,
                'medication': {
                  'advanceAmount': 900,
                  'finalized': true,
                  'finalAmount': 200,
                },
                'extraCharges': [
                  {'id': 'medication', 'amount': 200},
                ],
              },
            ),
          ),
        ),
      );
      expect(find.text('NT\$ 900'), findsOneWidget);
      expect(find.text('NT\$ 200'), findsOneWidget);
      expect(find.text('已扣回訂單應收'), findsOneWidget);
      expect(find.text('NT\$ 700'), findsOneWidget);
      expect(find.text('NT\$ 800'), findsOneWidget);
      expect(find.text('NT\$ 3600'), findsOneWidget);
      expect(find.text('整筆還需補款'), findsOneWidget);
      expect(find.text('NT\$ 100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
