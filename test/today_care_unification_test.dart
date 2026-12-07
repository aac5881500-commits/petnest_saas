import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_task_item.dart';
import 'package:petnest_saas/core/widgets/shop_task_center_button.dart';
import 'package:petnest_saas/core/navigation/admin_booking_route.dart';
import 'package:petnest_saas/features/room/widgets/operations_workbench.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';
import 'operations_workbench_test.dart' as fixtures;
import 'package:petnest_saas/features/room/widgets/operations_workbench_data.dart';

ShopTaskItem item(String id, ShopTaskType type) => ShopTaskItem(
  id: id,
  type: type,
  shopId: 'shop',
  title: id,
  subtitle: '測試申請',
  statusLabel: '待確認',
  targetType: 'booking',
  targetId: id,
);

Widget app(
  ShopTaskCenterSnapshot snapshot, {
  DateTime? date,
  ValueChanged<WidgetBuilder>? onTaskPage,
}) {
  final original = fixtures.fixtureData('none');
  return MaterialApp(
    home: Scaffold(
      body: OperationsWorkbench(
        view: WorkbenchView.tasks,
        shift: true,
        taskSnapshot: snapshot,
        data: OperationsWorkbenchData(
          rooms: original.rooms,
          bookings: original.bookings,
          calendar: original.calendar,
          occupancies: original.occupancies,
          report: original.report,
          date: date ?? original.date,
          today: original.today,
          palette: original.palette,
        ),
        selectedRoomId: '',
        onSelectRoom: (_) {},
        onDateSelected: (_) {},
        onOrder: (_) {},
        onRoomRecord: (_) {},
        onCare: (_) {},
        onRoomStatus: (_, _) {},
        onReports: () {},
        onTaskPage: onTaskPage,
      ),
    ),
  );
}

void main() {
  testWidgets('requests join care filters without duplicating medication', (
    tester,
  ) async {
    WidgetBuilder? opened;
    await tester.pumpWidget(
      app(
        ShopTaskCenterSnapshot(
          items: [
            item('booking-1', ShopTaskType.booking),
            item('camera-1', ShopTaskType.cameraShare),
            item('duplicate-medication', ShopTaskType.medication),
          ],
        ),
        onTaskPage: (builder) => opened = builder,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('新預約 1'), findsOneWidget);
    expect(find.text('攝影機申請 1'), findsOneWidget);
    expect(find.textContaining('duplicate-medication'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('shift-category-新預約')));
    await tester.pumpAndSettle();
    expect(find.textContaining('booking-1 ·'), findsOneWidget);
    expect(find.textContaining('camera-1 ·'), findsNothing);
    await tester.tap(find.textContaining('booking-1 ·'));
    await tester.pump();
    expect(opened, isNotNull);
    final page = opened!(tester.element(find.byType(OperationsWorkbench)));
    expect(page, isA<AdminBookingRouteGate>());
  });

  testWidgets('live requests are excluded from historical care dates', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        ShopTaskCenterSnapshot(
          items: [item('current-request', ShopTaskType.booking)],
        ),
        date: DateTime(2026, 11, 5),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('新預約 0'), findsOneWidget);
    expect(find.textContaining('current-request'), findsNothing);
  });

  testWidgets('request failures remain visible with retry', (tester) async {
    await tester.pumpWidget(
      app(const ShopTaskCenterSnapshot(bookingErrorCode: 'permission-denied')),
    );
    await tester.pumpAndSettle();
    expect(find.text('重新整理'), findsOneWidget);
    expect(find.textContaining('部分資料尚未取得'), findsOneWidget);
  });

  testWidgets('shared shortcut selects today care in dashboard', (
    tester,
  ) async {
    String? selected;
    final navigation = ShopDashboardNavigation();
    await tester.pumpWidget(
      MaterialApp(
        home: ShopDashboardNavigationScope(
          navigation: navigation,
          desktop: true,
          openEntry: (id) async {
            selected = id;
          },
          child: const Scaffold(body: ShopTaskCenterButton(shopId: 'shop')),
        ),
      ),
    );
    await tester.tap(find.byTooltip('今日照護'));
    await tester.pump();
    expect(selected, 'order-today-care');
    expect(find.byTooltip('今日待辦'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    navigation.dispose();
  });
}
