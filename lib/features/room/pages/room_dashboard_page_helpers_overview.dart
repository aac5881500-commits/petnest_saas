part of 'room_dashboard_page.dart';

extension _RoomDashboardPageOverview on _RoomDashboardPageState {
  Widget _roomsOverview({
    Widget? stats,
    required bool desktop,
    required List<Map<String, dynamic>> rooms,
    required List<_DashRoom> filtered,
    required List<_DashRoom> allRows,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required List<String> typeNames,
    required String typeFilter,
    required int emptyCount,
    required int disabledCount,
    required int usingCount,
    required int cleaningCount,
    required int closedCount,
    required int blockedCount,
    required bool reportsOn,
    required bool splitSelect,
  }) {
    final Widget header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final heading = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '房務總覽',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(
                      '${DateFormat('yyyy/MM/dd').format(selectedDate)} · 選擇日期',
                    ),
                    onPressed: _busyKeys.isNotEmpty
                        ? null
                        : () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (date != null && mounted) {
                              _updateSplitState(() => selectedDate = date);
                            }
                          },
                  ),
                ],
              );
              return heading;
            },
          ),
        ),
        _dateBar(desktop: desktop),
        _filters(rooms: rooms, typeNames: typeNames, typeFilter: typeFilter),
        ?stats,
        if (!reportsOn)
          _summaries(
            desktop: desktop,
            emptyCount: emptyCount,
            disabledCount: disabledCount,
            usingCount: usingCount,
            cleaningCount: cleaningCount,
            closedCount: closedCount,
            blockedCount: blockedCount,
          ),
      ],
    );

    if (!desktop) {
      return NestedScrollView(
        headerSliverBuilder: (context, innerScrolled) => [
          SliverToBoxAdapter(
            child: Column(
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: TextField(
                    controller: _roomSearch,
                    decoration: InputDecoration(
                      hintText: '搜尋房號、房型或寵物',
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _roomQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: '清除搜尋',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _roomSearch.clear();
                                _updateSplitState(() => _roomQuery = '');
                              },
                            ),
                    ),
                    onChanged: (value) =>
                        _updateSplitState(() => _roomQuery = value.trim()),
                  ),
                ),
              ],
            ),
          ),
        ],
        body: rooms.isEmpty
            ? const Center(child: Text('尚無房間'))
            : _groupedList(
                filtered: filtered,
                allRows: allRows,
                bookings: bookings,
                occupancies: occupancies,
                calendarStatus: calendarStatus,
                dense: true,
                splitSelect: false,
                reportsOn: reportsOn,
                selectedRoomId: _selectedRoomId,
              ),
      );
    }

    final String displayRoomId = _displayRoomId(filtered);
    _syncDesktopRoomSelection(displayRoomId);
    final _DashRoom? selectedRow = _roomById(filtered, displayRoomId);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              header,
              const SizedBox(height: 12),
              Expanded(
                child: RoomWorkbenchSplit(
                  rooms: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '房間列表',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${filtered.length} / ${rooms.length} 間',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF667085),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _roomSearch,
                        decoration: InputDecoration(
                          hintText: '搜尋房號、房型或寵物',
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.search, size: 20),
                          suffixIcon: _roomQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: '清除搜尋',
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () {
                                    _roomSearch.clear();
                                    _updateSplitState(() => _roomQuery = '');
                                  },
                                ),
                        ),
                        onChanged: (value) =>
                            _updateSplitState(() => _roomQuery = value.trim()),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: rooms.isEmpty
                            ? const Center(child: Text('尚無房間'))
                            : _groupedList(
                                filtered: filtered,
                                allRows: allRows,
                                bookings: bookings,
                                occupancies: occupancies,
                                calendarStatus: calendarStatus,
                                dense: true,
                                splitSelect: false,
                                reportsOn: reportsOn,
                                workbench: true,
                                selectedRoomId: displayRoomId,
                              ),
                      ),
                    ],
                  ),
                  detail: _roomRecordPane(row: selectedRow),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alternativeOverview({
    required List<_DashRoom> rows,
    required List<_DashRoom> allRows,
    required List<Map<String, dynamic>> rooms,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required DailyCareReportCenterSnapshot? report,
    required List<String> typeNames,
    required String typeFilter,
  }) {
    return OperationsWorkbench(
      key: ValueKey((_deskView, _layout)),
      shift: _deskView == OrderManagementView.today,
      canManageOrder: _mayEditOrder,
      shopId: widget.shopId,
      onOrderDeparture: (choice) =>
          _showOrder(choice.id, data: choice.data, section: 2),
      onTaskPage: _showShiftTask,
      view: _layout,
      data: OperationsWorkbenchData(
        rooms: rooms.map(OperationsRoom.new).toList(),
        bookings: _bookingChoices(bookings),
        calendar: calendarStatus,
        occupancies: occupancies,
        report: report,
        date: selectedDate,
        palette: roomPalette,
        today: DailyCareDateHelper.todayInTaipei(),
      ),
      selectedRoomId: _selectedRoomId,
      onSelectRoom: (id) => _updateSplitState(() => _selectedRoomId = id),
      onDateSelected: (date) => _updateSplitState(() => selectedDate = date),
      busy: _busyKeys.isNotEmpty,
      onOrder: (choice) => _showOrder(choice.id, data: choice.data),
      onOrderCare: _canManageCare || _canManageDaycare || _reportsOn
          ? (choice) => _showOrder(choice.id, data: choice.data, section: 1)
          : null,
      onRoomRecord: (room) => _openCalendar(room.data),
      onRoomStatus: (room, status) => _polishedRoomAction(
        room: room,
        status: status,
        bookings: bookings,
        occupancies: occupancies,
        calendarStatus: calendarStatus,
        report: report,
      ),
      onCare: (item) => _showShiftTask(
        (_) => DailyCareReportCenterPage(
          shopId: widget.shopId,
          initialBookingId: item.bookingId,
          focusBookingId: item.bookingId,
          focusServiceType: item.serviceType,
          focusRecordDate: item.recordDate,
          focusSessionIndex: item.sessionIndex,
        ),
      ),
      onReports: () {
        if (_reportsOn) _openOrderManagementView(OrderManagementView.reports);
      },
      onCamera: _deskView != OrderManagementView.rooms && _canManageCameras
          ? () => openShopCameraAccessPage(context, widget.shopId)
          : null,
    );
  }

  Widget _opsStats({
    required bool desktop,
    required int checkedInCount,
    required int cleaningCount,
    required int pendingHousekeeping,
    required int pendingReports,
    VoidCallback? onPendingHousekeeping,
  }) {
    final List<_OpsStat> items = <_OpsStat>[
      _OpsStat(
        icon: Icons.login,
        label: '入住中',
        count: checkedInCount,
        color: roomPalette.color('checked_in'),
      ),
      _OpsStat(
        icon: Icons.cleaning_services_outlined,
        label: '待清潔',
        count: cleaningCount,
        color: roomPalette.color('cleaning'),
      ),
      _OpsStat(
        icon: Icons.assignment_outlined,
        label: '房務待辦',
        count: pendingHousekeeping,
        color: const Color(0xFF6A1B9A),
        onTap: onPendingHousekeeping,
      ),
      _OpsStat(
        icon: Icons.edit_note_outlined,
        label: '待填回報',
        count: pendingReports,
        color: const Color(0xFFE65100),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: desktop
          ? Row(
              children: items
                  .map(
                    (_OpsStat item) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _opsStatCard(item),
                      ),
                    ),
                  )
                  .toList(),
            )
          : GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 2.6,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: items.map(_opsStatCard).toList(),
            ),
    );
  }

  Widget _opsStatCard(_OpsStat item) {
    final Widget card = Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: <Widget>[
          Icon(item.icon, color: item.color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '${item.count}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: item.color,
                  ),
                ),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (item.onTap == null) {
      return card;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(12),
        child: card,
      ),
    );
  }

  Widget _summaries({
    required bool desktop,
    required int emptyCount,
    required int disabledCount,
    required int usingCount,
    required int cleaningCount,
    required int closedCount,
    required int blockedCount,
  }) {
    final List<Widget> cards = <Widget>[
      _summaryCard(
        title: '空房',
        count: emptyCount,
        presentation: RoomStatusPresentation.available(),
        onTap: () =>
            _updateSplitState(() => _quickFilter = RoomOverviewFilter.vacant),
      ),
      _summaryCard(
        title: '使用中',
        count: usingCount,
        presentation: RoomStatusPresentation.stayCheckedIn(),
        onTap: () =>
            _updateSplitState(() => _quickFilter = RoomOverviewFilter.inUse),
      ),
      _summaryCard(
        title: '清潔中',
        count: cleaningCount,
        presentation: RoomStatusPresentation.cleaning(),
        onTap: () =>
            _updateSplitState(() => _quickFilter = RoomOverviewFilter.cleaning),
      ),
      _summaryCard(
        title: '當日關閉',
        count: closedCount,
        presentation: RoomStatusPresentation.closed(),
        onTap: () =>
            _updateSplitState(() => _quickFilter = RoomOverviewFilter.closed),
      ),
      _summaryCard(
        title: '維修中',
        count: blockedCount,
        presentation: RoomStatusPresentation.maintenance(),
        onTap: () => _updateSplitState(
          () => _quickFilter = RoomOverviewFilter.maintenance,
        ),
      ),
      if (disabledCount > 0)
        _summaryCard(
          title: '未啟用',
          count: disabledCount,
          presentation: RoomStatusPresentation.disabled(),
          onTap: () => _updateSplitState(
            () => _quickFilter = RoomOverviewFilter.disabled,
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: desktop
          ? Row(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: cards[i]),
                ],
              ],
            )
          : SizedBox(
              height: 78,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cards.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: 8),
                itemBuilder: (_, int i) =>
                    SizedBox(width: 108, child: cards[i]),
              ),
            ),
    );
  }

  Widget _summaryCard({
    required String title,
    required int count,
    required RoomStatusPresentation presentation,
    required VoidCallback onTap,
  }) {
    presentation = roomPalette.apply(presentation);
    return Material(
      color: presentation.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: presentation.border),
          ),
          child: Column(
            children: <Widget>[
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: presentation.color,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: presentation.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
