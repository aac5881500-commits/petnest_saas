part of 'operations_workbench.dart';

extension _OperationsWorkbenchTasks on _OperationsWorkbenchState {
  Widget _taskBoard(bool narrow) {
    final tasks = data.tasks
        .where(
          (task) =>
              (_taskState == null || task.state == _taskState) &&
              _matches(
                '${task.roomName} ${task.pets} ${task.title} ${task.booking?.id ?? ''}',
              ) &&
              (_type == '全部' ||
                  data.rooms.any(
                    (room) => room.id == task.roomId && room.type == _type,
                  )),
        )
        .toList();
    return OperationsSurface(
      child: ListView(
        children: [
          _title(data.isToday ? '今日待辦任務' : '當日待辦任務', Icons.checklist_outlined),
          const SizedBox(height: 6),
          Text(
            '查看日期：${data.date.year}/${opsShortDate(data.date)} '
            '週${const ['一', '二', '三', '四', '五', '六', '日'][data.date.weekday - 1]}'
            '${data.isToday ? ' · 今天' : ''}',
            key: const ValueKey('task-board-date'),
            style: const TextStyle(
              color: opsBlue,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.isToday
                ? '抵達與離店、房務清潔與照護回報，依工作類型集中處理。'
                : '正在查看 ${opsShortDate(data.date)} 的任務；照護歷史請至每日回報中心。',
            style: const TextStyle(color: opsMuted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in [
                ('待處理', OperationsTaskState.pending),
                ('進行中', OperationsTaskState.active),
                ('已完成', OperationsTaskState.completed),
              ])
                ChoiceChip(
                  label: Text(
                    '${entry.$1}  ${data.tasks.where((task) => task.state == entry.$2).length}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  selected: _taskState == entry.$2,
                  selectedColor: const Color(0xFFEAF0FF),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: _taskState == entry.$2 ? opsBlue : opsLine,
                  ),
                  onSelected: (_) =>
                      _updateSplitState(() => _taskState = entry.$2),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _searchBox(),
          const SizedBox(height: 14),
          if (!narrow)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F5FA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 65,
                    child: Text(
                      '時間',
                      style: TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '房號／寵物',
                      style: TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      '任務內容',
                      style: TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ),
                  SizedBox(
                    width: 104,
                    child: Text(
                      '狀態／操作',
                      style: TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          for (final group in OperationsTaskGroup.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 10),
              child: Row(
                children: [
                  Icon(
                    [
                      Icons.login_outlined,
                      Icons.cleaning_services_outlined,
                      Icons.assignment_outlined,
                    ][group.index],
                    size: 18,
                    color: opsBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${['抵達與離店', '房務清潔', '照護回報'][group.index]}（${tasks.where((task) => task.group == group).length}）',
                      style: const TextStyle(
                        color: opsInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!tasks.any((task) => task.group == group))
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: opsLine),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: OperationsEmpty(
                  title: ['目前沒有抵達或離店任務', '目前沒有房務任務', '目前沒有照護任務'][group.index],
                  message: group == OperationsTaskGroup.care && !data.isToday
                      ? '歷史場次請由每日回報中心查詢。'
                      : '此分類沒有符合目前條件的任務。\n新的工作會自動顯示在這裡。',
                  compact: true,
                  icon: [
                    Icons.event_available_outlined,
                    Icons.cleaning_services_outlined,
                    Icons.task_alt,
                  ][group.index],
                ),
              )
            else
              for (final task in tasks.where((task) => task.group == group))
                _taskRow(task, narrow),
          ],
        ],
      ),
    );
  }

  void _runTask(OperationsTask task) {
    if (task.booking != null) {
      widget.onOrder(task.booking!);
    } else if (task.care != null) {
      widget.onCare(task.care!);
    } else {
      final rooms = data.rooms.where((room) => room.id == task.roomId);
      if (rooms.isNotEmpty) widget.onRoomRecord(rooms.first);
    }
  }

  Widget _taskRow(OperationsTask task, bool narrow) {
    final room = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          task.roomName,
          style: const TextStyle(
            color: opsInk,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          task.pets.isEmpty ? '—' : task.pets,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: opsMuted, fontSize: 12),
        ),
      ],
    );
    final contents = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          task.title,
          style: const TextStyle(
            color: opsInk,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          task.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: opsMuted, height: 1.5, fontSize: 11),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: _selectedTask == task.id
            ? const Color(0xFFEFF4FF)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(color: _selectedTask == task.id ? opsBlue : opsLine),
        ),
        child: InkWell(
          onTap: () {
            _updateSplitState(() => _selectedTask = task.id);
            if (task.roomId.isNotEmpty) widget.onSelectRoom(task.roomId);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: room),
                          OperationsBadge(task.time),
                        ],
                      ),
                      const SizedBox(height: 10),
                      contents,
                      const SizedBox(height: 10),
                      _action(task.action, () => _runTask(task)),
                    ],
                  )
                : Row(
                    children: [
                      SizedBox(
                        width: 65,
                        child: Text(
                          task.time,
                          style: const TextStyle(color: opsInk, fontSize: 13),
                        ),
                      ),
                      Expanded(flex: 3, child: room),
                      const SizedBox(width: 8),
                      Expanded(flex: 4, child: contents),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 104,
                        child: _action(task.action, () => _runTask(task)),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _taskDetail() {
    final matching = data.tasks.where((task) => task.id == _selectedTask);
    if (matching.isEmpty) {
      return _section('選取任務詳情', Icons.touch_app_outlined, [
        const OperationsEmpty(
          title: '今天的工作，一件件完成',
          message: '點選左側任務，查看相關訂單與操作入口。\n沒有任務時，也可以從房況總覽選擇房間。',
          compact: true,
        ),
        if (_selected != null)
          _action(
            '查看 ${_selected!.name} 房務',
            () => _showRoom(_selected!),
            icon: Icons.meeting_room_outlined,
          ),
      ]);
    }
    final task = matching.first;
    return _section('選取任務詳情', Icons.touch_app_outlined, [
      Text(
        '${task.roomName}　${task.pets}',
        style: const TextStyle(
          color: opsInk,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 12),
      OperationsBadge(task.title),
      const SizedBox(height: 14),
      Text(
        task.subtitle,
        style: const TextStyle(color: opsMuted, height: 1.7, fontSize: 13),
      ),
      const SizedBox(height: 18),
      _action(task.action, () => _runTask(task), primary: true),
    ]);
  }
}
