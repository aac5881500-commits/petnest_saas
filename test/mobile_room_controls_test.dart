import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';
import 'operations_workbench_test.dart' as fixtures;

void main() {
  testWidgets('task content identifies selected day after daily navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(fixtures.fixture(WorkbenchView.tasks, 'empty'));
    await tester.pumpAndSettle();
    final label = find.byKey(const ValueKey('task-board-date'));
    expect(tester.widget<Text>(label).data, '查看日期：2026/11/06 週五 · 今天');
    await tester.tap(find.byTooltip('下一天'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(label).data, '查看日期：2026/11/07 週六');
    expect(find.text('當日待辦任務'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile timeline header opens calendar and selects any day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(fixtures.fixture(WorkbenchView.timeline, 'empty'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('下一天'), findsNothing);
    final header = find
        .byWidgetPredicate(
          (widget) =>
              widget is InkWell &&
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'timeline-header-',
              ),
        )
        .first;
    await tester.ensureVisible(header);
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('15').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('2026/11/15 · 點日期選日'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    testWidgets('mobile controls fit width $width at large text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final view in [
        WorkbenchView.rooms,
        WorkbenchView.tasks,
        WorkbenchView.timeline,
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(fixtures.fixture(view, 'empty', scale: 1.5));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('mobile-room-toolbar')),
          findsOneWidget,
        );
        for (final tooltip in [
          if (view != WorkbenchView.timeline) ...['上一天', '下一天'],
          '更多篩選',
        ]) {
          final bounds = tester.getRect(find.byTooltip(tooltip));
          expect(bounds.left, greaterThanOrEqualTo(0));
          expect(bounds.right, lessThanOrEqualTo(width));
        }
        await tester.tap(
          find.byKey(const ValueKey('mobile-room-stats-toggle')),
        );
        await tester.pumpAndSettle();
        // Both right-hand statistics cards fit entirely inside the viewport.
        final stat = tester.getRect(find.text('待填回報').first);
        expect(stat.right, lessThanOrEqualTo(width));
        expect(tester.takeException(), isNull, reason: view.name);
      }
    });
  }
  testWidgets('short phone can reach room type filter and room list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      fixtures.fixture(WorkbenchView.rooms, 'empty', scale: 1.5),
    );
    await tester.pumpAndSettle();
    final filter = find.byTooltip('更多篩選');
    await tester.ensureVisible(filter);
    await tester.pumpAndSettle();
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('全部房型'), findsOneWidget);
    await tester.tap(
      find.ancestor(
        of: find.text('全部房型'),
        matching: find.byType(CheckedPopupMenuItem<String>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('房間列表'));
    await tester.pumpAndSettle();
    expect(find.text('房間列表').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room card date follows selected day, not just today', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(fixtures.fixture(WorkbenchView.rooms, 'empty'));
    await tester.pumpAndSettle();
    final date = find.byKey(const ValueKey('room-card-date-A1'));
    expect(tester.widget<Text>(date).data, '2026/11/06 週五 · 今天');
    await tester.tap(find.byTooltip('下一天'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(date).data, '2026/11/07 週六');
    await tester.tap(find.text('今天'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(date).data, '2026/11/06 週五 · 今天');
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile daily navigation and today keep existing date behavior', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(fixtures.fixture(WorkbenchView.rooms, 'empty'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下一天'));
    await tester.pumpAndSettle();
    expect(find.text('2026/11/07'), findsOneWidget);
    await tester.tap(find.text('今天'));
    await tester.pumpAndSettle();
    expect(find.text('2026/11/06'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
