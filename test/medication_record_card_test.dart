import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_medication_task.dart';
import 'package:petnest_saas/features/medication/medication_record_card.dart';

void main() {
  for (final width in [320.0, 760.0]) {
    testWidgets('紀錄資訊卡保留原時間與提早退房原因，無溢出 $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MedicationRecordCard(
                entry: BookingMedicationTask(
                  id: 't',
                  pet: '測試',
                  scheduledAt: DateTime(2026, 12, 6),
                  result: 'skipped',
                  finished: true,
                  types: '擦藥',
                  earlyCheckout: true,
                ),
                room: 'A02',
                owner: '飼主',
                scheduled: '12/06 09:00',
                actual: '12/05 21:59',
                note: '提早接走',
                medicines: const [
                  ListTile(title: Text('藥品 A'), subtitle: Text('薄擦')),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('提早退房・後續未執行'), findsOneWidget);
      expect(find.text('未執行確認時間'), findsOneWidget);
      expect(find.text('12/06 09:00'), findsOneWidget);
      expect(find.text('提早接走'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
