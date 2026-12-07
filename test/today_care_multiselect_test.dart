import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/room/widgets/room_status_chip.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';
import 'operations_workbench_test.dart' as fixture;
import 'booking_care_flow_test.dart' as care;

List<RoomDayBookingChoice> bookings() {
  final data = Map<String, dynamic>.from(
    jsonDecode(
          jsonEncode(care.booking()).replaceAll('2026-11-10', '2026-11-06'),
        )
        as Map,
  );
  final medication = Map<String, dynamic>.from(data['medication'] as Map);
  final tasks = List<dynamic>.from(medication['tasks'] as List);
  tasks.add({
    ...Map<String, dynamic>.from(tasks.first as Map),
    'id': 'm2',
    'scheduledAt': '2026-11-06T04:30:00Z',
    'result': 'pending',
    'finished': false,
    'actualAt': null,
  });
  medication['tasks'] = tasks;
  data['medication'] = medication;
  return [RoomDayBookingChoice(id: 'medication', data: data)];
}

void main() {
  for (final width in [320.0, 1440.0]) {
    testWidgets(
      'multiple care types use OR and reports ignore time filters at $width',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 1000);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          fixture.fixture(
            WorkbenchView.rooms,
            'busy',
            shift: true,
            extraBookings: bookings(),
            canManageCare: true,
          ),
        );
        await tester.pumpAndSettle();
        final reports = find.byKey(const ValueKey('shift-category-回報'));
        final medication = find.byKey(const ValueKey('shift-category-用藥'));
        final all = find.byKey(const ValueKey('shift-category-全部類型'));
        await tester.tap(reports);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(reports).selected, isTrue);
        expect(find.byKey(const ValueKey('shift-time-filter')), findsNothing);
        expect(find.text('未定時'), findsNothing);
        expect(find.text('晚間照護回報'), findsNWidgets(2));
        await tester.tap(medication);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(reports).selected, isTrue);
        expect(tester.widget<FilterChip>(medication).selected, isTrue);
        expect(find.text('已選 2 類 · 共 4 項 · 待辦 3 項'), findsOneWidget);
        final time = find.byKey(const ValueKey('shift-time-filter'));
        expect(time, findsOneWidget);
        await tester.tap(
          find
              .descendant(
                of: time,
                matching: find.byWidgetPredicate(
                  (widget) => widget is IconButton && widget.onPressed != null,
                ),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('10:00').last);
        await tester.pumpAndSettle();
        expect(find.text('晚間照護回報'), findsNWidgets(2));
        expect(find.text('已選 2 類 · 共 3 項 · 待辦 2 項'), findsOneWidget);
        await tester.tap(medication);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('shift-time-filter')), findsNothing);
        await tester.tap(all);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(all).selected, isTrue);
        expect(tester.widget<FilterChip>(medication).selected, isFalse);
        expect(tester.widget<FilterChip>(reports).selected, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
