part of 'room_dashboard_page.dart';

extension _RoomDashboardPageNavigation on _RoomDashboardPageState {
  void _openOrderManagementView(OrderManagementView view) {
    _updateSplitState(() {
      _deskView = view;
      _openBooking = null;
      _activeShiftTask = null;
    });
    final navigation = ShopDashboardNavigationScope.maybeOf(context);
    if (navigation != null && navigation.desktop) {
      navigation.openEntry(view.destinationId);
    }
  }

  OrderManagementView get _deskView => _careNavigation.selected;

  set _deskView(OrderManagementView value) => _careNavigation.select(value);

  bool get _canOpenOrders => _canManageCare || _canManageDaycare;

  void _showShiftTask(WidgetBuilder builder) {
    if (MediaQuery.sizeOf(context).width >= 1250) {
      _updateSplitState(() {
        _openBooking = null;
        _activeShiftTask = builder;
      });
    } else {
      Navigator.of(context).push<void>(MaterialPageRoute(builder: builder));
    }
  }

  bool _mayEditOrder(Map<String, dynamic>? data) =>
      _canManageCare ||
      (_canManageDaycare && AdminBookingRoute.isDaycareBooking(data));

  void _showOrder(String id, {Map<String, dynamic>? data, int section = 0}) {
    if (MediaQuery.sizeOf(context).width >= 1250) {
      if (_openBooking?.id == id && _openBooking?.section == section) return;
      _updateSplitState(() {
        _activeShiftTask = null;
        _openBooking = (id: id, data: data, section: section);
      });
      return;
    }
    AdminBookingRoute.open(
      context,
      bookingId: id,
      data: data,
      shopId: widget.shopId,
      canEdit: _mayEditOrder(data),
      initialSection: section,
    );
  }

  CareReportTarget? get _reportTarget => _careNavigation.target;

  void _openCareReportResult(CareReportTarget target) {
    _updateSplitState(() => _careNavigation.open(target));
  }

  void _closeCareReportResult() {
    _updateSplitState(_careNavigation.close);
  }
}
