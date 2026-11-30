import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_experience.dart';

void main() {
  testWidgets(
    'report entry keeps check-in open above long customer details on desktop and phone',
    (tester) async {
      for (final width in [1900.0, 393.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdminBookingDetailExperience(
                scope: '',
                workflow: true,
                initialSection: 1,
                worksheetPrimarySection: 0,
                worksheetHeader: const Text('訂單摘要'),
                worksheetDetails: const SizedBox(
                  height: 1100,
                  child: Text('飼主資料'),
                ),
                sectionBuilder: (i, _, __) => i == 0
                    ? FilledButton(onPressed: () {}, child: const Text('辦理入住'))
                    : Text('section-$i'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('辦理入住'), findsOneWidget);
        expect(tester.getTopLeft(find.text('辦理入住')).dy, lessThan(400));
        expect(
          tester.getTopLeft(find.text('辦理入住')).dy,
          lessThan(tester.getTopLeft(find.text('飼主資料')).dy),
        );
        expect(tester.takeException(), isNull);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
