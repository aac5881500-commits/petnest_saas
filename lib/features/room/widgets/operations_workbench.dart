import 'package:petnest_saas/core/models/stay_service_end.dart';
import 'dart:async';
import 'package:petnest_saas/core/models/shop_task_item.dart';
import 'package:petnest_saas/core/services/shop_task_center_service.dart';
import 'package:petnest_saas/core/navigation/admin_booking_route.dart';
import 'package:petnest_saas/features/shop/pages/shop_camera_access_page.dart';
import 'package:petnest_saas/features/room/widgets/room_status_legend.dart';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_item.dart';
import 'package:petnest_saas/features/room/widgets/room_status_chip.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';
import 'operations_workbench_data.dart';
import 'package:petnest_saas/core/models/booking_medication_task.dart';
import 'package:petnest_saas/core/models/booking_service_task.dart';
import 'package:petnest_saas/features/medication/medication_task_page.dart';
import 'package:petnest_saas/features/medication/care_task_dialog.dart';

// Feature sections retain the original library and private state.
part 'operations_workbench_helpers_data.dart';
part 'operations_workbench_helpers_actions.dart';
part 'operations_workbench_helpers_overview.dart';
part 'operations_workbench_helpers_rooms.dart';
part 'operations_workbench_helpers_calendar.dart';
part 'operations_workbench_helpers_room_details.dart';
part 'operations_workbench_helpers_tasks.dart';
part 'operations_workbench_helpers_shift.dart';
part 'operations_workbench_timeline.dart';
part 'operations_workbench_surfaces.dart';

const opsInk = Color(0xFF17213E);
const opsMuted = Color(0xFF778198);
const opsBlue = Color(0xFF2864E8);
const opsLine = Color(0xFFE5EAF3);
const opsBackground = Color(0xFFF5F7FB);

typedef _ShiftEntry = ({
  String time,
  String title,
  String room,
  String pets,
  String category,
  String action,
  IconData icon,
  bool attention,
  bool complete,
  VoidCallback run,
});

/// The production presentation. Visual tests instantiate this same widget;
/// there is no separate mockup implementation or fabricated live data.
class OperationsWorkbench extends StatefulWidget {
  const OperationsWorkbench({
    super.key,
    required this.view,
    required this.data,
    required this.selectedRoomId,
    required this.onSelectRoom,
    required this.onDateSelected,
    required this.onOrder,
    this.onOrderCare,
    required this.onRoomRecord,
    required this.onCare,
    required this.onRoomStatus,
    required this.onReports,
    this.onCamera,
    this.settings,
    this.taskSnapshot,
    this.busy = false,
    this.shift = false,
    this.shopId = '',
    this.canManageOrder,
    this.onOrderDeparture,
    this.onTaskPage,
  });
  final WorkbenchView view;
  final bool shift;
  final String shopId;
  final bool Function(Map<String, dynamic>)? canManageOrder;
  final ValueChanged<RoomDayBookingChoice>? onOrderDeparture;
  final ValueChanged<WidgetBuilder>? onTaskPage;
  final OperationsWorkbenchData data;
  final String selectedRoomId;
  final ValueChanged<String> onSelectRoom;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<RoomDayBookingChoice> onOrder;
  final ValueChanged<RoomDayBookingChoice>? onOrderCare;
  final ValueChanged<OperationsRoom> onRoomRecord;
  final ValueChanged<DailyCareReportCenterItem> onCare;
  final void Function(OperationsRoom, String) onRoomStatus;
  final VoidCallback onReports;
  final VoidCallback? onCamera;
  final Widget? settings;
  final ShopTaskCenterSnapshot? taskSnapshot;
  final bool busy;
  @override
  State<OperationsWorkbench> createState() => _OperationsWorkbenchState();
}

class _OperationsWorkbenchState extends State<OperationsWorkbench> {
  void _updateSplitState(VoidCallback update) => setState(update);

  ShopTaskCenterBinding? _taskBinding;
  StreamSubscription<ShopTaskCenterSnapshot>? _taskSubscription;
  ShopTaskCenterSnapshot? _taskSnapshot;
  bool _tasksLoading = false;
  bool _tasksFailed = false;
  int _taskGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadUnifiedTasks();
  }

  final _search = TextEditingController();
  String _query = '', _filter = '全部', _type = '全部';
  OperationsTaskState? _taskState = OperationsTaskState.pending;
  String? _selectedTask;
  String? _shiftRoom, _shiftTime;
  final Set<String> _shiftCategories = {};
  bool _monthTimeline = false;
  DateTime? _calendarMonth;
  final Set<String> _collapsedTypes = {};
  OperationsWorkbenchData get data => widget.data;
  @override
  void dispose() {
    _taskGeneration++;
    _taskSubscription?.cancel();
    _taskBinding?.close();
    _search.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OperationsWorkbench oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId != widget.shopId ||
        oldWidget.shift != widget.shift ||
        oldWidget.taskSnapshot != widget.taskSnapshot) {
      _loadUnifiedTasks();
    }
    if (oldWidget.data.date.month != data.date.month ||
        oldWidget.data.date.year != data.date.year) {
      _calendarMonth = null;
    }
  }

  @override
  Widget build(BuildContext context) => widget.shift
      ? _shift()
      : LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 1150;
            final medium = box.maxWidth >= 800;
            final room = _selected;
            Widget body;
            if (widget.view == WorkbenchView.rooms) {
              body = wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 286, child: _roomList(narrow: false)),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 5, child: _monthCalendar(room)),
                              const SizedBox(width: 14),
                              Expanded(flex: 4, child: _roomDetails(room)),
                            ],
                          ),
                        ),
                      ],
                    )
                  : medium
                  ? Row(
                      children: [
                        Expanded(flex: 4, child: _roomList(narrow: true)),
                        const SizedBox(width: 12),
                        Expanded(flex: 6, child: _monthCalendar(room)),
                      ],
                    )
                  : _roomList(narrow: true);
            } else if (widget.view == WorkbenchView.tasks) {
              body = wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 66, child: _taskBoard(false)),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 34,
                          child: ListView(
                            children: [
                              _roomGrid(),
                              const SizedBox(height: 14),
                              _taskDetail(),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _taskBoard(box.maxWidth < 700);
            } else {
              body = wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 74, child: _timeline(false)),
                        const SizedBox(width: 14),
                        Expanded(flex: 26, child: _roomDetails(room)),
                      ],
                    )
                  : _timeline(true);
            }
            if (box.maxWidth < 700) {
              return ColoredBox(
                color: opsBackground,
                child: CustomScrollView(
                  key: const ValueKey('mobile-room-page-scroll'),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          children: [
                            _toolbar(),
                            ExpansionTile(
                              key: const ValueKey('mobile-room-stats-toggle'),
                              title: const Text(
                                '房況統計',
                                style: TextStyle(fontSize: 13),
                              ),
                              children: [
                                _statsRow(),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      sliver: SliverToBoxAdapter(
                        child: SizedBox(
                          height: (box.maxHeight * .75).clamp(480.0, 900.0),
                          child: body,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  ...ScrollConfiguration.of(context).dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: ColoredBox(
                color: opsBackground,
                child: Padding(
                  padding: EdgeInsets.all(wide ? 18 : 10),
                  child: Column(
                    children: [
                      if (box.maxWidth < 700) ...[
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                box.maxHeight *
                                (box.maxHeight < 700 ? .25 : .5),
                          ),
                          child: SingleChildScrollView(
                            key: const ValueKey('mobile-room-controls-scroll'),
                            child: Column(
                              children: [
                                _toolbar(),
                                const SizedBox(height: 10),
                                _statsRow(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ] else ...[
                        // On a short mobile viewport keep controls reachable without consuming
                        // the work area: filters remain available in a scrollable toolbar.
                        SizedBox(
                          height: wide ? null : 60,
                          child: wide
                              ? _toolbar()
                              : SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: SizedBox(
                                    width: widget.view == WorkbenchView.timeline
                                        ? 1130
                                        : 1000,
                                    child: _toolbar(),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        if (box.maxHeight >= 620) ...[
                          _statsRow(),
                          const SizedBox(height: 14),
                        ],
                      ],
                      Expanded(child: body),
                    ],
                  ),
                ),
              ),
            );
          },
        );
}
