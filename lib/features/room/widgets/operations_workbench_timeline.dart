part of 'operations_workbench.dart';

class OperationsTimeline extends StatefulWidget {
  const OperationsTimeline({
    super.key,
    required this.data,
    required this.rooms,
    required this.days,
    required this.selectedRoomId,
    required this.onSelect,
    this.onDateSelected,
  });
  final ValueChanged<DateTime>? onDateSelected;
  final OperationsWorkbenchData data;
  final List<OperationsRoom> rooms;
  final List<DateTime> days;
  final String selectedRoomId;
  final void Function(OperationsRoom, DateTime) onSelect;

  @override
  State<OperationsTimeline> createState() => _OperationsTimelineState();
}

class _OperationsTimelineState extends State<OperationsTimeline> {
  final _horizontal = ScrollController();
  OperationsWorkbenchData get data => widget.data;
  List<OperationsRoom> get rooms => widget.rooms;
  List<DateTime> get days => widget.days;
  String get selectedRoomId => widget.selectedRoomId;
  void Function(OperationsRoom, DateTime) get onSelect => widget.onSelect;

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const roomWidth = 142.0;
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final rowHeight = 76.0 + math.max(0.0, textScale - 1) * 48;
      final headerHeight = 59.0 + math.max(0.0, textScale - 1) * 32;
      final dayWidth = math.max(
        108.0,
        (box.maxWidth - roomWidth) / days.length,
      );
      final width = roomWidth + dayWidth * days.length;
      Widget cell(
        Widget child, {
        double? width,
        Color color = Colors.white,
        double? height,
      }) => Container(
        width: width ?? dayWidth,
        height: height ?? rowHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          border: const Border(
            right: BorderSide(color: opsLine),
            bottom: BorderSide(color: opsLine),
          ),
        ),
        child: child,
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border.all(color: opsLine)),
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {
                ...ScrollConfiguration.of(context).dragDevices,
                PointerDeviceKind.mouse,
              },
            ),
            child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: width > box.maxWidth + 0.5,
              scrollbarOrientation: ScrollbarOrientation.bottom,
              child: SingleChildScrollView(
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(
                  bottom: width > box.maxWidth + 0.5 ? 12 : 0,
                ),
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          cell(
                            const Text(
                              '房間／房型',
                              style: TextStyle(
                                color: opsInk,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            width: roomWidth,
                            height: headerHeight,
                            color: const Color(0xFFF7F9FD),
                          ),
                          for (final day in days)
                            cell(
                              InkWell(
                                key: ValueKey(
                                  'timeline-header-${opsDateKey(day)}',
                                ),
                                onTap: widget.onDateSelected == null
                                    ? null
                                    : () async {
                                        final selected = await showDatePicker(
                                          context: context,
                                          initialDate: day,
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime(2100),
                                        );
                                        if (selected != null && mounted) {
                                          widget.onDateSelected?.call(selected);
                                        }
                                      },
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      opsShortDate(day),
                                      style: TextStyle(
                                        color:
                                            DateUtils.isSameDay(day, data.date)
                                            ? opsBlue
                                            : opsInk,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '週${['一', '二', '三', '四', '五', '六', '日'][day.weekday - 1]}',
                                      style: const TextStyle(
                                        color: opsMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              height: headerHeight,
                              color: DateUtils.isSameDay(day, data.date)
                                  ? const Color(0xFFE7EFFF)
                                  : const Color(0xFFF7F9FD),
                            ),
                        ],
                      ),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final type
                                in rooms.map((room) => room.type).toSet()) ...[
                              Container(
                                width: width,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                color: const Color(0xFFEEEDF9),
                                child: Text(
                                  '$type（${rooms.where((room) => room.type == type).length} 間）',
                                  style: const TextStyle(
                                    color: Color(0xFF65608A),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              for (final room in rooms.where(
                                (room) => room.type == type,
                              ))
                                Row(
                                  children: [
                                    cell(
                                      Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              room.name,
                                              style: const TextStyle(
                                                color: opsInk,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              data
                                                  .day(room, data.date)
                                                  .status
                                                  .presentation
                                                  .label,
                                              style: TextStyle(
                                                color: data
                                                    .day(room, data.date)
                                                    .status
                                                    .color,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      width: roomWidth,
                                      color: room.id == selectedRoomId
                                          ? const Color(0xFFEDF3FF)
                                          : Colors.white,
                                    ),
                                    SizedBox(
                                      width: dayWidth * days.length,
                                      height: rowHeight,
                                      child: Stack(
                                        children: [
                                          Row(
                                            children: [
                                              for (final day in days)
                                                cell(
                                                  _dayCell(room, day),
                                                  color:
                                                      DateUtils.isSameDay(
                                                        day,
                                                        data.date,
                                                      )
                                                      ? const Color(0xFFF1F5FE)
                                                      : Colors.white,
                                                ),
                                            ],
                                          ),
                                          ..._bars(room, dayWidth, rowHeight),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget _dayCell(OperationsRoom room, DateTime day) {
    final facts = data.day(room, day);
    final label = facts.orders.length > 1
        ? '${facts.orders.length} 筆訂單'
        : facts.status.label;
    return InkWell(
      onTap: () => onSelect(room, day),
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: facts.status.color.withValues(alpha: .055),
          borderRadius: BorderRadius.circular(7),
          border:
              room.id == selectedRoomId && DateUtils.isSameDay(day, data.date)
              ? Border.all(color: opsBlue, width: 1.4)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          facts.spanId.isEmpty ? label : '',
          textAlign: TextAlign.center,
          style: TextStyle(color: facts.status.color, fontSize: 11),
        ),
      ),
    );
  }

  List<Widget> _bars(OperationsRoom room, double dayWidth, double rowHeight) {
    final bars = <Widget>[];
    var first = 0;
    while (first < days.length) {
      final start = first;
      final facts = data.day(room, days[start]);
      final id = facts.spanId;
      if (id.isEmpty) {
        first++;
        continue;
      }
      var end = start + 1;
      while (end < days.length && data.day(room, days[end]).spanId == id) {
        end++;
      }
      final color = facts.status.color;
      final label = facts.pets.isEmpty ? '已預訂' : facts.pets;
      bars.add(
        Positioned(
          left: start * dayWidth + 4,
          top: (rowHeight - 46) / 2,
          width: (end - start) * dayWidth - 8,
          height: 46,
          child: Material(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(8),
            child: Tooltip(
              message: '$label・${opsOrderRange(facts.preferred!.data)}',
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Row(
                      children: [
                        for (var index = start; index < end; index++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              label:
                                  '${room.name} ${opsShortDate(days[index])} $label',
                              child: InkWell(
                                onTap: () => onSelect(room, days[index]),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$label　${opsOrderRange(facts.preferred!.data)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      first = end;
    }
    return bars;
  }
}
