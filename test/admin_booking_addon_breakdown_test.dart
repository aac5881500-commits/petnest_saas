import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_addon_breakdown.dart';

void main() {
  for (final width in [390.0, 1000.0]) {
    testWidgets('加購採訂單小計顯示數量寵物且不混入用藥 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdminBookingAddonBreakdown(
                booking: {
                  'pets': [
                    {'petId': 'p', 'name': '布丁'},
                  ],
                  'addons': [
                    {
                      'name': '每日陪玩',
                      'price': 50,
                      'count': 4,
                      'total': 200,
                      'selectedPetIds': ['p'],
                    },
                    {'name': '歡迎點心', 'amount': 100},
                    {'id': 'medication', 'name': '用藥', 'amount': 900},
                  ],
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('原報價內含加購・2 項'), findsOneWidget);
      expect(find.textContaining('加購小計 NT\$ 300'), findsOneWidget);
      expect(find.text('每日陪玩'), findsOneWidget);
      expect(find.textContaining('單價 NT\$ 50 × 4'), findsOneWidget);
      expect(find.textContaining('布丁'), findsOneWidget);
      expect(find.text('NT\$ 900'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
