part of 'operations_workbench.dart';

extension _OperationsWorkbenchCalendar on _OperationsWorkbenchState {
  List<DateTime> get _days {
    if (_monthTimeline) {
      final first = DateTime(data.date.year, data.date.month);
      return List.generate(
        DateTime(first.year, first.month + 1, 0).day,
        (index) => first.add(Duration(days: index)),
      );
    }
    final first = DateUtils.dateOnly(
      data.date,
    ).subtract(Duration(days: data.date.weekday - 1));
    return List.generate(7, (index) => first.add(Duration(days: index)));
  }

  Widget _monthCalendar(OperationsRoom? room) {
    final month = _calendarMonth ?? DateTime(data.date.year, data.date.month);
    final offset = month.weekday % 7;
    final length = DateTime(month.year, month.month + 1, 0).day;
    return OperationsSurface(
      child: ListView(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF3FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.meeting_room_outlined,
                  color: opsBlue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room == null ? '房間月曆' : room.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        color: opsInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room == null ? '選擇房間，查看預訂與房況' : room.type,
                      style: const TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (room != null)
                OperationsBadge(
                  data.day(room, data.date).status.presentation.label,
                  color: data.day(room, data.date).status.color,
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: '上個月',
                onPressed: () => _updateSplitState(
                  () => _calendarMonth = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${month.year} 年 ${month.month} 月',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: opsInk,
                ),
              ),
              IconButton(
                tooltip: '下個月',
                onPressed: () => _updateSplitState(
                  () => _calendarMonth = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final label in ['日', '一', '二', '三', '四', '五', '六'])
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        label,
                        style: const TextStyle(color: opsMuted, fontSize: 11),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 4,
              runSpacing: 5,
              children: [
                for (var index = 0; index < offset + length; index++)
                  SizedBox(
                    width: (box.maxWidth - 24) / 7,
                    height: 54,
                    child: index < offset
                        ? null
                        : Builder(
                            builder: (_) {
                              final date = DateTime(
                                month.year,
                                month.month,
                                index - offset + 1,
                              );
                              final facts = room == null
                                  ? null
                                  : data.day(room, date);
                              final selected = DateUtils.isSameDay(
                                date,
                                data.date,
                              );
                              final color = facts?.status.color ?? opsMuted;
                              return Material(
                                color: selected
                                    ? const Color(0xFFEAF1FF)
                                    : color.withValues(alpha: .035),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                  side: BorderSide(
                                    color: selected ? opsBlue : opsLine,
                                    width: selected ? 1.6 : 1,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(9),
                                  onTap: room == null || widget.busy
                                      ? null
                                      : () => widget.onDateSelected(date),
                                  child: Tooltip(
                                    message: facts?.status.label ?? '尚未選擇房間',
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '${date.day}',
                                          style: TextStyle(
                                            color: selected ? opsBlue : opsInk,
                                            fontWeight: selected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _legend(),
          const SizedBox(height: 20),
          const Divider(color: opsLine),
          const SizedBox(height: 14),
          _title('近期訂單', Icons.event_note_outlined),
          const SizedBox(height: 10),
          if (room == null)
            const OperationsEmpty(
              title: '選一間房，開始查看',
              message: '房間的預訂日期與近期訂單會一起顯示在這裡。',
              compact: true,
            )
          else
            ..._upcoming(room),
        ],
      ),
    );
  }

  List<Widget> _upcoming(OperationsRoom room) {
    final orders =
        data.bookings
            .where(
              (order) =>
                  order.data['roomId'] == room.id &&
                  workbenchBookingEnd(
                        order.data,
                      )?.isAfter(data.date.subtract(const Duration(days: 1))) ==
                      true,
            )
            .toList()
          ..sort(
            (a, b) => (workbenchBookingStart(a.data) ?? data.date).compareTo(
              workbenchBookingStart(b.data) ?? data.date,
            ),
          );
    if (orders.isEmpty) {
      return [
        const OperationsEmpty(
          title: '近期還沒有預訂',
          message: '下一筆有效訂單會自動出現在這裡。\n你仍可查看房況，或管理房間開放日期。',
          compact: true,
        ),
      ];
    }
    return [
      for (final order in orders.take(4))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: InkWell(
            onTap: () => widget.onOrder(order),
            borderRadius: BorderRadius.circular(9),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFE),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_outlined, size: 16, color: opsBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${opsOrderRange(order.data)}  ${opsPets(order.data)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: opsInk),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 16, color: opsMuted),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  Widget _legend() => RoomStatusLegend(palette: data.palette, fontSize: 10);

  Widget _section(
    String title,
    IconData icon,
    List<Widget> children, {
    Widget? action,
  }) => OperationsSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(title, icon, action: action),
        const SizedBox(height: 15),
        ...children,
      ],
    ),
  );

  Widget _timeline(bool narrow) {
    final rooms = _rooms;
    final days = _days;
    return OperationsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title('房況時間表', Icons.calendar_view_week_outlined),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('timeline-date-picker'),
              onPressed: widget.busy ? null : _pickDate,
              icon: const Icon(Icons.calendar_month_outlined, size: 16),
              label: Text(
                '${data.date.year}/${opsShortDate(data.date)} · 點日期選日',
                style: const TextStyle(fontSize: 12),
              ),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
            ),
          ),
          const SizedBox(height: 16),
          _searchBox(),
          const SizedBox(height: 14),
          _legend(),
          const SizedBox(height: 16),
          Expanded(
            child: rooms.isEmpty
                ? OperationsEmpty(
                    title: data.rooms.isEmpty ? '房況時間表，等你準備好' : '找不到符合條件的房間',
                    message: data.rooms.isEmpty
                        ? '新增房間後，預訂、空房與清潔狀態會在這裡排成清楚的時間表。'
                        : '調整搜尋或篩選，就能繼續查看其他房間。',
                    icon: Icons.calendar_view_week_outlined,
                  )
                : OperationsTimeline(
                    data: data,
                    rooms: rooms,
                    days: days,
                    selectedRoomId: _selected?.id ?? '',
                    onDateSelected: widget.busy ? null : widget.onDateSelected,
                    onSelect: (room, day) {
                      widget.onSelectRoom(room.id);
                      widget.onDateSelected(day);
                      if (narrow) _showRoomAt(room, day);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
