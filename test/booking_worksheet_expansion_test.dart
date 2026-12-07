import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_experience.dart';

void main() {
  testWidgets('工作單原地展開高度漸變，保留捲動位置及表單內容', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminBookingDetailExperience(
            scope: '',
            workflow: true,
            worksheetHeader: const SizedBox(height: 250),
            sectionBuilder: (index, experience, display) => SizedBox(
              height: 400,
              child: index == 3 ? const TextField() : Text('內容 $index'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final header = find.byKey(const ValueKey('booking-tab-3'));
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(header).dy;
    final card = find.byKey(const ValueKey('worksheet-section-3'));
    final closedHeight = tester.getSize(card).height;
    await tester.tap(header);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final middleHeight = tester.getSize(card).height;
    expect(tester.getTopLeft(header).dy, closeTo(before, 1));
    await tester.pumpAndSettle();
    final openHeight = tester.getSize(card).height;
    expect(middleHeight, greaterThan(closedHeight));
    expect(middleHeight, lessThan(openHeight));
    expect(tester.getTopLeft(header).dy, closeTo(before, 1));
    await tester.enterText(find.byType(TextField), '保留草稿');
    await tester.tap(header);
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(find.text('保留草稿'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
