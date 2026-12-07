import 'package:flutter/material.dart';
import 'package:petnest_saas/features/room/pages/room_dashboard_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/medication/care_report_navigation.dart';

void main() {
  testWidgets(
    'phone tabs return from an open order to overview, including same tab',
    (tester) async {
      final navigation = CareReportNavigation(OrderManagementView.today);
      navigation.open((
        shopId: 'shop',
        bookingId: 'booking',
        taskKey: null,
        canManage: true,
      ));
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              appBar: AppBar(
                bottom: MobileOrderManagementTabs(
                  views: OrderManagementView.values,
                  selected: navigation.selected,
                  onSelected: (view) => setState(() => navigation.select(view)),
                ),
              ),
              body: Text(
                navigation.target == null
                    ? 'overview-${navigation.selected.name}'
                    : 'open-order',
              ),
            ),
          ),
        ),
      );
      expect(find.text('open-order'), findsOneWidget);
      await tester.tap(find.text('今日照護'));
      await tester.pumpAndSettle();
      expect(find.text('overview-today'), findsOneWidget);
      await tester.tap(find.text('回報'));
      await tester.pumpAndSettle();
      expect(find.text('overview-reports'), findsOneWidget);
    },
  );

  const target = (
    shopId: 'shop',
    bookingId: 'booking',
    taskKey: 'task',
    canManage: true,
  );
  test('opening a care task preserves its source destination', () {
    final navigation = CareReportNavigation('today');
    navigation.open(target);
    expect(navigation.selected, 'today');
    expect(navigation.target, target);
    navigation.close();
    expect(navigation.selected, 'today');
    expect(navigation.target, isNull);
  });
  test('selecting the current tab returns to its overview', () {
    final navigation = CareReportNavigation('today');
    navigation.open(target);
    navigation.select('today');
    expect(navigation.target, isNull);
  });
  test('today and reports never share an open order', () {
    final navigation = CareReportNavigation('today');
    navigation.open(target);
    navigation.select('reports');
    expect(navigation.target, isNull);
    navigation.open((
      shopId: 'shop',
      bookingId: 'other',
      taskKey: null,
      canManage: true,
    ));
    navigation.select('today');
    expect(navigation.target, isNull);
    navigation.select('reports');
    expect(navigation.target, isNull);
  });
}
