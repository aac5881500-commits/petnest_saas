import 'package:petnest_saas/core/models/booking_medication_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_entitlement.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_item.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_schedule.dart';
import 'package:petnest_saas/features/admin/widgets/order_care_progress_tables.dart';

DailyCareReportCenterItem session(
  int day,
  int index, {
  bool done = false,
  bool locked = false,
  bool canOperate = true,
}) => DailyCareReportCenterItem(
  id: '$day-$index',
  shopId: 's',
  bookingId: 'b',
  sessionIndex: index,
  sessionName: '第${index + 1}次照護',
  recordDate: DateTime(2026, 11, day),
  entitlement: const DailyCareEntitlement(enabled: true, finalReports: 3),
  isCompleted: done,
  reportsLocked: locked,
  canOperate: canOperate,
  photoCount: done ? 3 : 0,
);

void main() {
  test('提早退房標示由紀錄旗標判斷，一般未執行保持原狀', () {
    final booking = <String, dynamic>{
      'status': 'checked_out',
      'medication': {
        'state': 'confirmed',
        'tasks': [
          for (final early in [true, false])
            {
              'id': '$early',
              'petId': 'p',
              'scheduledAt': '2026-12-06T09:00:00+08:00',
              'result': 'skipped',
              'finished': true,
              'earlyCheckout': early,
            },
        ],
      },
    };
    final tasks = BookingMedicationTask.fromBooking(booking);
    final data = AdminBookingScheduleData(
      shopId: 's',
      bookingId: 'b',
      booking: booking,
      canEdit: false,
    );
    final presentation = BookingSchedulePresentation(
      data,
      ColorScheme.fromSeed(seedColor: Colors.brown),
    );
    final views = [
      for (final task in tasks)
        presentation.resolve(
          BookingScheduleEntry(
            kind: BookingScheduleKind.medication,
            time: task.scheduledAt,
            title: '擦藥',
            completed: true,
            medication: task,
          ),
          DateTime(2026, 12, 6),
        ),
    ];
    expect(views[0].status, '提早退房・未執行');
    expect(views[1].status, '已記錄・未執行');
    expect(views[0].tone, isNot(views[1].tone));
  });

  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('回報表日期場次對應正確，$width 寬不溢出', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      DailyCareReportCenterItem? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OrderDailyCareProgressTable(
                sessions: [
                  for (var day = 15; day <= 17; day++)
                    for (var index = 0; index < 3; index++)
                      session(day, index, done: day == 15),
                ],
                onSelect: (item) => selected = item,
              ),
            ),
          ),
        ),
      );
      expect(find.text('已完成 3/9 場'), findsOneWidget);
      expect(find.text('11/15'), findsOneWidget);
      expect(find.byType(Table), findsOneWidget);
      await tester.tap(find.text('＋ 填寫').first);
      expect(selected?.id, '16-0');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('鎖定或無權限不能填寫，已完成鎖定紀錄仍可查看', (tester) async {
    DailyCareReportCenterItem? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderDailyCareProgressTable(
            sessions: [
              session(15, 0, locked: true),
              session(15, 1, canOperate: false),
              session(15, 2, locked: true, done: true),
            ],
            onSelect: (item) => selected = item,
          ),
        ),
      ),
    );
    await tester.tap(find.text('已鎖定'));
    expect(selected, isNull);
    await tester.tap(find.text('＋ 填寫'));
    expect(selected, isNull);
    await tester.tap(find.text('已完成'));
    expect(selected?.id, '15-2');
  });
  testWidgets('同時間兩隻寵物分開保留，點右箭頭可選最晚時間', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final entries = [
      BookingScheduleEntry(
        kind: BookingScheduleKind.medication,
        time: DateTime.utc(2026, 11, 15, 1),
        title: '口服藥',
        detail: '布丁',
      ),
      BookingScheduleEntry(
        kind: BookingScheduleKind.medication,
        time: DateTime.utc(2026, 11, 15, 1),
        title: '擦藥',
        detail: '咪咪',
      ),
      BookingScheduleEntry(
        kind: BookingScheduleKind.service,
        time: DateTime.utc(2026, 11, 15, 13),
        title: '陪玩',
        detail: '布丁',
      ),
      BookingScheduleEntry(
        kind: BookingScheduleKind.medication,
        time: DateTime.utc(2026, 11, 16, 3),
        title: '晚間用藥',
        detail: '咪咪',
      ),
    ];
    BookingScheduleEntry? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderCareScheduleProgressTable(
            entries: entries,
            onSelect: (item) => selected = item,
          ),
        ),
      ),
    );
    expect(find.textContaining('布丁'), findsWidgets);
    expect(find.textContaining('咪咪'), findsWidgets);
    await tester.tap(find.text('擦藥'));
    expect(selected, same(entries[1]));
    expect(find.text('向右查看更多時段'), findsOneWidget);
    await tester.tap(find.text('向右查看更多時段'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('陪玩'));
    expect(selected, same(entries[2]));
    expect(tester.takeException(), isNull);
  });
  for (final width in [390.0, 1440.0]) {
    testWidgets('手機矩陣與桌面共用待到點及到點提醒文字和顏色 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime.now();
      BookingScheduleEntry entry(String id, DateTime time) =>
          BookingScheduleEntry(
            kind: BookingScheduleKind.medication,
            time: time,
            title: '擦藥',
            detail: id,
            medication: BookingMedicationTask(
              id: id,
              pet: id,
              scheduledAt: time,
              result: 'pending',
              finished: false,
              types: '擦藥',
            ),
          );
      final future = entry('未來', now.add(const Duration(hours: 2)));
      final due = entry('到點', now.subtract(const Duration(hours: 1)));
      const data = AdminBookingScheduleData(
        shopId: 's',
        bookingId: 'b',
        booking: {'status': 'checked_in'},
        canEdit: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderCareScheduleProgressTable(
              entries: [due, future],
              scheduleData: data,
              onSelect: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('未來\n待到點'), findsOneWidget);
      expect(find.text('到點\n已到點・尚未記錄'), findsOneWidget);
      final colors = Theme.of(
        tester.element(find.byType(OrderCareScheduleProgressTable)),
      ).colorScheme;
      final shared = BookingSchedulePresentation(data, colors);
      final futureMaterial = tester.widget<Material>(
        find
            .ancestor(of: find.text('未來\n待到點'), matching: find.byType(Material))
            .first,
      );
      final dueMaterial = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('到點\n已到點・尚未記錄'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(futureMaterial.color, shared.resolve(future, now).tone);
      expect(dueMaterial.color, shared.resolve(due, now).tone);
      expect(dueMaterial.color, isNot(futureMaterial.color));
      expect(tester.takeException(), isNull);
    });
  }
}
