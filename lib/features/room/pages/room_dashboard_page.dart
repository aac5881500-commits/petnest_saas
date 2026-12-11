import 'package:petnest_saas/features/shop/widgets/hotel_admin_scaffold.dart';
import 'package:petnest_saas/features/shop/widgets/camera/shop_camera_share_entry.dart';
import 'package:petnest_saas/core/widgets/shop_task_center_panel.dart';
import 'package:petnest_saas/features/shop/pages/shop_camera_access_page.dart';
import 'package:petnest_saas/features/medication/care_report_navigation.dart';
import '../../medication/care_task_dialog.dart';
import 'package:petnest_saas/features/room/widgets/room_status_palette_state.dart';
// 檔案名稱：lib/features/room/pages/room_dashboard_page.dart
// 訂單管理、今日與照護、房況及回報的內容頁。

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';
import 'package:intl/intl.dart';
import 'package:petnest_saas/core/constants/shop_permission_keys.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_item.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_snapshot.dart';
import 'package:petnest_saas/core/presentation/room_day_status.dart';
import 'package:petnest_saas/core/presentation/room_status_presentation.dart';
import 'package:petnest_saas/core/services/daily_care_report_center_service.dart';
import 'package:petnest_saas/core/services/daycare_occupancy_service.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/core/utils/natural_sort.dart';
import 'package:petnest_saas/core/widgets/shop_task_center_button.dart';
import 'package:petnest_saas/features/auth/pages/room_calendar_page.dart';
import 'package:petnest_saas/features/room/pages/housekeeping_setting_page.dart';
import 'package:petnest_saas/features/room/widgets/room_status_chip.dart';
import 'package:petnest_saas/features/shop/pages/daily_care_report_center_page.dart';

import 'package:petnest_saas/features/room/widgets/room_workbench_layout.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:petnest_saas/features/admin/pages/admin_booking_list_page.dart';
import 'package:petnest_saas/features/room/widgets/operations_workbench.dart';
import 'package:petnest_saas/features/room/widgets/operations_workbench_data.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';
import 'package:petnest_saas/core/navigation/admin_booking_route.dart';
import 'package:petnest_saas/core/models/daily_care_date_helper.dart';

// Feature sections retain the original library and private state.
part 'room_dashboard_page_helpers_navigation.dart';
part 'room_dashboard_page_helpers_order_pane.dart';
part 'room_dashboard_page_helpers_data.dart';
part 'room_dashboard_page_helpers_permissions.dart';
part 'room_dashboard_page_helpers_workspace.dart';
part 'room_dashboard_page_helpers_layout.dart';
part 'room_dashboard_page_helpers_overview.dart';
part 'room_dashboard_page_helpers_actions.dart';
part 'room_dashboard_page_helpers_selection.dart';
part 'room_dashboard_page_helpers_records.dart';
part 'room_dashboard_page_helpers_filters.dart';
part 'room_dashboard_page_helpers_room_list.dart';
part 'room_dashboard_page_helpers_feedback.dart';
part 'room_dashboard_page_components.dart';

enum OrderManagementView {
  today('order-today-care'),
  orders('AdminBookingListPage'),
  rooms('order-rooms'),
  reports('order-reports');

  const OrderManagementView(this.destinationId);
  final String destinationId;
}

/// Compact order workspace navigation shown only on phone layouts.
class MobileOrderManagementTabs extends StatelessWidget
    implements PreferredSizeWidget {
  const MobileOrderManagementTabs({
    super.key,
    required this.views,
    required this.selected,
    required this.onSelected,
  });

  final List<OrderManagementView> views;
  final OrderManagementView selected;
  final ValueChanged<OrderManagementView> onSelected;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Material(
      color: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: .35),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: DefaultTabController(
        key: ValueKey('${views.join(',')}:$selected'),
        length: views.length,
        initialIndex: views.indexOf(selected).clamp(0, views.length - 1),
        child: TabBar(
          dividerHeight: 0,
          labelPadding: EdgeInsets.zero,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(4),
          indicator: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          labelColor: Theme.of(context).colorScheme.onPrimary,
          unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
          onTap: (index) => onSelected(views[index]),
          tabs: [
            for (final view in views)
              Tab(
                text: switch (view) {
                  OrderManagementView.orders => '訂單',
                  OrderManagementView.today => '今日照護',
                  OrderManagementView.rooms => '房況',
                  OrderManagementView.reports => '回報',
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class _DashRoom {
  const _DashRoom({
    required this.room,
    required this.label,
    required this.presentation,
    this.booking,
    this.bookingId = '',
    this.dayBookings = const <RoomDayBookingChoice>[],
    this.pendingSessions = 0,
  });

  final Map<String, dynamic> room;
  final String label;
  final RoomStatusPresentation presentation;
  final Map<String, dynamic>? booking;
  final String bookingId;
  final List<RoomDayBookingChoice> dayBookings;
  final int pendingSessions;

  String get id => (room['id'] ?? '').toString();
  String get name => (room['name'] ?? '').toString();
  String get typeName {
    final String name = (room['roomTypeName'] ?? '').toString().trim();
    return name.isEmpty ? '未分類' : name;
  }

  bool get needsHousekeeping {
    return RoomStatusPresentation.countsAsHousekeepingTodo(presentation);
  }

  bool needsAction({required bool reportsOn}) {
    if (needsHousekeeping) {
      return true;
    }
    if (reportsOn && label == '入住中' && pendingSessions > 0) {
      return true;
    }
    return false;
  }
}

class RoomDashboardPage extends StatefulWidget {
  const RoomDashboardPage({
    super.key,
    required this.shopId,
    this.initialView = OrderManagementView.orders,
  });

  final OrderManagementView initialView;

  final String shopId;

  @override
  State<RoomDashboardPage> createState() => _RoomDashboardPageState();
}

class _RoomDashboardPageState extends State<RoomDashboardPage>
    with
        ShopDashboardLeaveAware<RoomDashboardPage>,
        RoomStatusPaletteState<RoomDashboardPage> {
  void _updateSplitState(VoidCallback update) => setState(update);

  @override
  String get roomPaletteShopId => widget.shopId;
  @override
  bool get dashboardHasUnsavedChanges => false;
  @override
  bool get dashboardIsBusy => _busyKeys.isNotEmpty;
  static const double _desktopMin = 700;
  static const double _splitMin = 1100;
  static const Color _accent = Color(0xFF1565C0);

  DateTime selectedDate = DateTime.now();
  bool _loadingPermission = true;
  bool _hasPermission = false;
  bool _canFillDailyCare = false;
  bool _canManageCameras = false;
  bool _canManageCare = false;
  bool _canManageDaycare = false;

  String _selectedRoomTypeFilter = '__all__';
  RoomOverviewFilter _quickFilter = RoomOverviewFilter.all;
  final Set<String> _collapsedTypes = <String>{};
  final Set<String> _busyKeys = <String>{};
  late final _careNavigation = CareReportNavigation<OrderManagementView>(
    widget.initialView,
  );

  String _selectedRoomId = '';
  int _streamRetry = 0;
  final _roomSearch = TextEditingController();
  String _roomQuery = '';
  WorkbenchView _layout = WorkbenchView.rooms;
  ({String id, Map<String, dynamic>? data, int section})? _openBooking;

  WidgetBuilder? _activeShiftTask;
  bool _workPaneCollapsed = false;
  double? _workPaneWidth;

  bool _layoutChosen = false;

  @override
  void dispose() {
    _roomSearch.dispose();
    super.dispose();
  }

  DailyCareReportCenterSnapshot? _lastReport;

  DateTime get weekStart {
    final DateTime d = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    return d.subtract(Duration(days: d.weekday - 1));
  }

  List<DateTime> get weekDays {
    return List<DateTime>.generate(
      7,
      (int index) => weekStart.add(Duration(days: index)),
    );
  }

  String get dateStr => DateFormat('yyyy-MM-dd').format(selectedDate);

  @override
  void initState() {
    super.initState();
    _checkPermission();
    _loadLayout();
  }

  @override
  Widget build(BuildContext context) => _buildSplitContent(context);
}
