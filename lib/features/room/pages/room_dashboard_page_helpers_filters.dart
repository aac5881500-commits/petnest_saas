part of 'room_dashboard_page.dart';

extension _RoomDashboardPageFilters on _RoomDashboardPageState {
  Widget _dateBar({required bool desktop}) {
    final bool isToday = DateUtils.isSameDay(selectedDate, DateTime.now());
    return Padding(
      padding: EdgeInsets.fromLTRB(desktop ? 0 : 8, 6, desktop ? 0 : 8, 4),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: '上一週',
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              _updateSplitState(() {
                selectedDate = selectedDate.subtract(const Duration(days: 7));
              });
            },
          ),
          Expanded(
            child: Row(
              children: List<Widget>.generate(7, (int i) {
                final DateTime day = weekDays[i];
                final bool selected = DateUtils.isSameDay(day, selectedDate);
                final bool today = DateUtils.isSameDay(day, DateTime.now());
                const List<String> weekNames = <String>[
                  '一',
                  '二',
                  '三',
                  '四',
                  '五',
                  '六',
                  '日',
                ];
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _updateSplitState(() {
                        selectedDate = day;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? RoomStatusPresentation.checkedInColor.withValues(
                                alpha: 0.10,
                              )
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? RoomStatusPresentation.checkedInColor
                              : today
                              ? RoomStatusPresentation.checkedInColor
                                    .withValues(alpha: 0.45)
                              : Colors.transparent,
                          width: selected || today ? 1.4 : 1,
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            '${day.month}/${day.day}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? RoomStatusPresentation.checkedInColor
                                  : null,
                            ),
                          ),
                          Text(
                            weekNames[i],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: today
                                  ? RoomStatusPresentation.checkedInColor
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          IconButton(
            tooltip: '下一週',
            icon: const Icon(Icons.chevron_right),
            onPressed: () {
              _updateSplitState(() {
                selectedDate = selectedDate.add(const Duration(days: 7));
              });
            },
          ),
          TextButton(
            onPressed: isToday
                ? null
                : () {
                    _updateSplitState(() {
                      selectedDate = DateTime(
                        DateTime.now().year,
                        DateTime.now().month,
                        DateTime.now().day,
                      );
                    });
                  },
            child: const Text('今天'),
          ),
        ],
      ),
    );
  }

  Widget _filters({
    required List<Map<String, dynamic>> rooms,
    required List<String> typeNames,
    required String typeFilter,
  }) {
    Widget chip({
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                chip(
                  label: '全部',
                  selected: _quickFilter == RoomOverviewFilter.all,
                  onTap: () => _updateSplitState(
                    () => _quickFilter = RoomOverviewFilter.all,
                  ),
                ),
                chip(
                  label: '需處理',
                  selected: _quickFilter == RoomOverviewFilter.needs,
                  onTap: () => _updateSplitState(
                    () => _quickFilter = RoomOverviewFilter.needs,
                  ),
                ),
                if (_quickFilter == RoomOverviewFilter.housekeeping)
                  chip(
                    label: '房務待辦',
                    selected: true,
                    onTap: () => _updateSplitState(
                      () => _quickFilter = RoomOverviewFilter.all,
                    ),
                  ),
                chip(
                  label: '入住中',
                  selected: _quickFilter == RoomOverviewFilter.checkedIn,
                  onTap: () => _updateSplitState(
                    () => _quickFilter = RoomOverviewFilter.checkedIn,
                  ),
                ),
                chip(
                  label: '空房',
                  selected: _quickFilter == RoomOverviewFilter.vacant,
                  onTap: () => _updateSplitState(
                    () => _quickFilter = RoomOverviewFilter.vacant,
                  ),
                ),
                for (final entry in const {
                  RoomOverviewFilter.inUse: '使用中',
                  RoomOverviewFilter.cleaning: '清潔中',
                  RoomOverviewFilter.closed: '當日關閉',
                  RoomOverviewFilter.maintenance: '維修中',
                  RoomOverviewFilter.disabled: '未啟用',
                }.entries)
                  chip(
                    label: entry.value,
                    selected: _quickFilter == entry.key,
                    onTap: () =>
                        _updateSplitState(() => _quickFilter = entry.key),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                chip(
                  label: '全部 (${rooms.length})',
                  selected: typeFilter == '__all__',
                  onTap: () => _updateSplitState(
                    () => _selectedRoomTypeFilter = '__all__',
                  ),
                ),
                ...typeNames.map((String name) {
                  final int count = rooms.where((Map<String, dynamic> room) {
                    final String current = (room['roomTypeName'] ?? '')
                        .toString()
                        .trim();
                    return (current.isEmpty ? '未分類' : current) == name;
                  }).length;
                  return chip(
                    label: '$name ($count)',
                    selected: typeFilter == name,
                    onTap: () =>
                        _updateSplitState(() => _selectedRoomTypeFilter = name),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
