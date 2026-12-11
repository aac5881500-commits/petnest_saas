part of 'room_dashboard_page.dart';

extension _RoomDashboardPageLayout on _RoomDashboardPageState {
  Future<void> _loadLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_layoutKey);
      if (!mounted || _layoutChosen) return;
      _updateSplitState(
        () => _layout = WorkbenchView.values.firstWhere(
          (view) => view.name == saved,
          orElse: () => WorkbenchView.rooms,
        ),
      );
    } catch (_) {
      /* Storage unavailable: retain original view. */
    }
  }

  Future<void> _chooseLayout(WorkbenchView view) async {
    _updateSplitState(() {
      _layoutChosen = true;
      _layout = view;
      _deskView = OrderManagementView.rooms;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(_layoutKey, view.name);
      if (!saved) {
        throw StateError('preference save failed');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已切換排版，但此裝置無法儲存偏好。')));
      }
    }
  }

  Widget _workspace({
    required bool desktop,
    required List<Map<String, dynamic>> rooms,
    required List<QueryDocumentSnapshot> bookings,
    required List<QueryDocumentSnapshot> calendarDocs,
    required List<Map<String, dynamic>> occupancies,
    required DailyCareReportCenterSnapshot? report,
  }) {
    final content = _workspaceContent(
      desktop: desktop,
      rooms: rooms,
      bookings: bookings,
      calendarDocs: calendarDocs,
      occupancies: occupancies,
      report: report,
    );
    if (_deskView != OrderManagementView.rooms) return content;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
          child: RoomWorkbenchActions(
            onCamera: _canManageCameras
                ? () => openShopCameraAccessPage(context, widget.shopId)
                : null,
            settings: WorkbenchSettingsMenu(
              selected: _layout,
              enabled: _busyKeys.isEmpty,
              compact: true,
              onChanged: _chooseLayout,
              onHousekeeping: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      HousekeepingSettingPage(shopId: widget.shopId),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}
