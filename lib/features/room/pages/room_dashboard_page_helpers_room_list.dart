part of 'room_dashboard_page.dart';

extension _RoomDashboardPageRoomList on _RoomDashboardPageState {
  Widget _groupedList({
    required List<_DashRoom> filtered,
    required List<_DashRoom> allRows,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required bool dense,
    required bool splitSelect,
    required bool reportsOn,
    bool compact = false,
    bool workbench = false,
    String selectedRoomId = '',
  }) {
    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 32, color: Color(0xFF98A2B3)),
              const SizedBox(height: 12),
              const Text('沒有符合條件的房間'),
              TextButton(
                onPressed: () {
                  _roomSearch.clear();
                  _updateSplitState(() {
                    _roomQuery = '';
                    _quickFilter = RoomOverviewFilter.all;
                    _selectedRoomTypeFilter = '__all__';
                  });
                },
                child: const Text('清除搜尋與篩選'),
              ),
            ],
          ),
        ),
      );
    }
    final Map<String, List<_DashRoom>> groups = <String, List<_DashRoom>>{};
    for (final _DashRoom row in filtered) {
      groups.putIfAbsent(row.typeName, () => <_DashRoom>[]).add(row);
    }
    final List<String> keys = groups.keys.toList()..sort(naturalCompare);
    return ListView.builder(
      primary: workbench ? false : null,
      padding: EdgeInsets.only(bottom: workbench ? 12 : 24),
      itemCount: keys.length,
      itemBuilder: (BuildContext context, int index) {
        final String type = keys[index];
        final List<_DashRoom> rows = groups[type]!;
        final int need = rows
            .where((_DashRoom row) => row.needsAction(reportsOn: reportsOn))
            .length;
        final bool collapsed = _collapsedTypes.contains(type);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            InkWell(
              onTap: () {
                _updateSplitState(() {
                  if (collapsed) {
                    _collapsedTypes.remove(type);
                  } else {
                    _collapsedTypes.add(type);
                  }
                });
              },
              child: Padding(
                padding: EdgeInsets.fromLTRB(workbench ? 2 : 16, 10, 16, 6),
                child: Row(
                  children: <Widget>[
                    Icon(
                      collapsed
                          ? Icons.keyboard_arrow_right
                          : Icons.keyboard_arrow_down,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$type　${rows.length} 間${need > 0 ? '　需處理 $need' : ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!collapsed)
              ...rows.map(
                (_DashRoom row) => _roomTile(
                  row: row,
                  bookings: bookings,
                  occupancies: occupancies,
                  calendarStatus: calendarStatus,
                  dense: dense,
                  splitSelect: splitSelect,
                  reportsOn: reportsOn,
                  compact: compact,
                  workbench: workbench,
                  selectedRoomId: selectedRoomId,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _roomTile({
    required _DashRoom row,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required bool dense,
    required bool splitSelect,
    required bool reportsOn,
    required bool compact,
    bool workbench = false,
    String selectedRoomId = '',
  }) {
    final bool busy = _busyKeys.contains(_actionKey(row.id));
    final bool vacant = row.label == DaycareOccupancyService.vacantLabel;
    final bool selected = selectedRoomId == row.id;
    final DateTime today = DateTime.now();
    final dayLabels = <String>[];
    final List<Color> dots = weekDays.map((DateTime day) {
      final RoomDayStatus dayStatus = resolveRoomDayStatus(
        palette: roomPalette,
        date: day,
        today: today,
        room: Map<String, dynamic>.from(row.room),
        calendarStatus:
            (calendarStatus['${row.id}|${DateFormat('yyyy-MM-dd').format(day)}'] ??
                    '')
                .toString(),
        booking: _bookingOnDate(
          bookings: bookings,
          occupancies: occupancies,
          roomId: row.id,
          day: day,
        ),
      );
      dayLabels.add(dayStatus.label);
      return dayStatus.color;
    }).toList();
    if (workbench) {
      return _workbenchRoomTile(
        row: row,
        selected: selected,
        dots: dots,
        labels: dayLabels,
      );
    }
    final Widget actions = _rowActions(
      row: row,
      busy: busy,
      reportsOn: reportsOn,
      splitSelect: splitSelect,
    );
    final String pets = _petNames(row.booking);
    final Widget body = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 8 : (vacant ? 8 : 10),
      ),
      child: compact
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        row.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        row.typeName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      if (pets.isNotEmpty)
                        Text(
                          pets,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      if (row.booking != null)
                        Text(
                          (row.booking!['customerName'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: <Widget>[
                          RoomStatusChip(
                            presentation: row.presentation,
                            compact: true,
                          ),
                          if (reportsOn &&
                              row.label == '入住中' &&
                              row.pendingSessions > 0)
                            _pendingChip(row.pendingSessions),
                        ],
                      ),
                    ],
                  ),
                ),
                if (row.label == '入住中' && row.pendingSessions > 0)
                  const Icon(
                    Icons.chevron_right,
                    color: _RoomDashboardPageState._accent,
                  ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 78,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        row.typeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        row.name,
                        style: TextStyle(
                          fontSize: vacant ? 18 : 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (row.booking != null) ...<Widget>[
                        Text(
                          (row.booking!['customerName'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (pets.isNotEmpty)
                          Text(
                            pets,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        Text(
                          _stayRange(row.booking!),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                        ),
                      ] else
                        Text(
                          row.presentation.label,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                        ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                        child: RoomWeekDots(
                          colors: dots,
                          onDotTap: (int index) =>
                              _onWeekDotTap(row: row, index: index),
                        ),
                      ),
                      if (reportsOn &&
                          row.label == '入住中' &&
                          row.pendingSessions > 0) ...<Widget>[
                        const SizedBox(height: 6),
                        _pendingChip(row.pendingSessions),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RoomStatusChip(presentation: row.presentation, compact: dense),
              ],
            ),
    );
    return Material(
      color: selected ? const Color(0xFFF3F8FF) : Colors.white,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? const Color(0xFFF3F8FF) : null,
          border: Border.all(
            color: selected
                ? _RoomDashboardPageState._accent
                : (row.needsAction(reportsOn: reportsOn)
                      ? row.presentation.border
                      : Colors.grey.shade200),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: InkWell(
                onTap: () => _onRoomCardTap(row, openRecord: !splitSelect),
                child: body,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 4),
              child: actions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _workbenchRoomTile({
    required _DashRoom row,
    required bool selected,
    required List<Color> dots,
    required List<String> labels,
  }) {
    return RoomWorkbenchRoomCard(
      name: row.name,
      type: row.typeName,
      status: row.presentation,
      selected: selected,
      days: weekDays,
      colors: dots,
      labels: labels,
      selectedDate: selectedDate,
      pets: _petNames(row.booking),
      pending: _reportsOn ? row.pendingSessions : 0,
      onTap: () => _onRoomSurfaceTap(row),
      onDayTap: (index) => _onWeekDotTap(row: row, index: index),
    );
  }

  Widget _pendingChip(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE65100).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '待填 $count 場',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFFE65100),
        ),
      ),
    );
  }
}
