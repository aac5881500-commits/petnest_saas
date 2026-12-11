part of 'operations_workbench.dart';

extension _OperationsWorkbenchRooms on _OperationsWorkbenchState {
  Widget _roomList({required bool narrow}) {
    final rooms = _rooms;
    return OperationsSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(
            '房間列表',
            Icons.meeting_room_outlined,
            action: Text(
              '${rooms.length} / ${data.rooms.length} 間',
              style: const TextStyle(color: opsMuted, fontSize: 12),
            ),
          ),
          const SizedBox(height: 14),
          _searchBox(),
          const SizedBox(height: 12),
          Expanded(
            child: rooms.isEmpty
                ? OperationsEmpty(
                    title: data.rooms.isEmpty ? '先準備好第一間房' : '沒有符合條件的房間',
                    message: data.rooms.isEmpty
                        ? '建立房間後，就能在這裡查看房況與照護工作。'
                        : '試著調整搜尋條件或房型篩選。',
                    icon: Icons.meeting_room_outlined,
                  )
                : ListView(
                    children: [
                      for (final type
                          in rooms.map((room) => room.type).toSet()) ...[
                        InkWell(
                          onTap: () => _updateSplitState(() {
                            if (!_collapsedTypes.add(type)) {
                              _collapsedTypes.remove(type);
                            }
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Icon(
                                  _collapsedTypes.contains(type)
                                      ? Icons.chevron_right
                                      : Icons.expand_more,
                                  size: 16,
                                  color: opsMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    type,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: opsInk,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${rooms.where((room) => room.type == type).length} 間',
                                  style: const TextStyle(
                                    color: opsMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!_collapsedTypes.contains(type))
                          for (final room in rooms.where(
                            (room) => room.type == type,
                          ))
                            _roomTile(room, narrow),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _roomTile(OperationsRoom room, bool narrow) {
    final facts = data.day(room, data.date);
    final selected = _selected?.id == room.id;
    final pending = data.careItems
        .where((item) => item.roomId == room.id && item.isPendingFill)
        .length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFEEF3FF) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: selected ? opsBlue : opsLine),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () {
            widget.onSelectRoom(room.id);
            if (narrow) _showRoom(room);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            room.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: opsInk,
                            ),
                          ),
                          Text(
                            '${data.date.year}/${opsShortDate(data.date)} '
                            '週${const ['一', '二', '三', '四', '五', '六', '日'][data.date.weekday - 1]}'
                            '${data.isToday ? ' · 今天' : ''}',
                            key: ValueKey('room-card-date-${room.id}'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: opsMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OperationsBadge(
                      facts.status.presentation.label,
                      color: facts.status.color,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.pets_outlined,
                      size: 14,
                      color: facts.pets.isEmpty ? opsMuted : opsInk,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        facts.pets.isEmpty ? '等待下一位小房客' : facts.pets,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: opsMuted),
                      ),
                    ),
                    if (pending > 0)
                      OperationsBadge(
                        '待填 $pending',
                        color: const Color(0xFF9365D2),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roomGrid() => OperationsSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          '房況總覽',
          Icons.hotel_outlined,
          action: Text(
            '${data.rooms.length} 間',
            style: const TextStyle(color: opsMuted, fontSize: 12),
          ),
        ),
        const SizedBox(height: 14),
        if (data.rooms.isEmpty)
          const OperationsEmpty(
            title: '房間準備中',
            message: '建立房間後，即可一眼掌握每間房況。',
            compact: true,
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: SingleChildScrollView(
              child: LayoutBuilder(
                builder: (context, box) => Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final room in _rooms)
                      SizedBox(
                        width: (box.maxWidth - 14) / 3,
                        child: _gridRoom(room),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _gridRoom(OperationsRoom room) {
    final facts = data.day(room, data.date);
    return Material(
      color: facts.status.color.withValues(alpha: .065),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(
          color: _selected?.id == room.id
              ? opsBlue
              : facts.status.color.withValues(alpha: .2),
        ),
      ),
      child: InkWell(
        onTap: () {
          widget.onSelectRoom(room.id);
          _updateSplitState(() => _selectedTask = null);
        },
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            children: [
              Text(
                room.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: opsInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                facts.status.presentation.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: facts.status.color, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
