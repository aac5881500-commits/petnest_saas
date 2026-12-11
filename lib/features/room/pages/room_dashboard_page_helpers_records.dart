part of 'room_dashboard_page.dart';

extension _RoomDashboardPageRecords on _RoomDashboardPageState {
  Widget _roomRecordPane({
    required _DashRoom? row,
    bool detailsOnly = false,
    bool compact = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: row == null
          ? const Center(child: Text('從左側選擇房間，查看房況與當日操作'))
          : RoomCalendarPage(
              key: ValueKey<String>('room-record-${row.id}'),
              embedded: true,
              embeddedDetailsOnly: detailsOnly,
              compactWorkbench: compact,
              embeddedHeader: _recordIdentity(row),
              shopId: widget.shopId,
              roomId: row.id,
              roomName: row.name,
              roomTypeName: row.typeName,
              roomImageUrl: '',
              room: row.room,
              focusDate: selectedDate,
              onDateSelected: (date) {
                if (!DateUtils.isSameDay(date, selectedDate)) {
                  _updateSplitState(() => selectedDate = date);
                }
              },
            ),
    );
  }

  Widget _recordIdentity(_DashRoom row) {
    final String roomTypeId = (row.room['roomTypeId'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Row(
        children: <Widget>[
          _RoomTypeThumb(
            shopId: widget.shopId,
            roomTypeId: roomTypeId,
            size: 28,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        row.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    RoomStatusChip(
                      presentation: row.presentation,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  row.typeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
