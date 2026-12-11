part of 'operations_workbench.dart';

extension _OperationsWorkbenchData on _OperationsWorkbenchState {
  Future<void> _loadUnifiedTasks() async {
    final generation = ++_taskGeneration;
    await _taskSubscription?.cancel();
    _taskBinding?.close();
    _taskBinding = null;
    if (!mounted || generation != _taskGeneration) return;
    if (!widget.shift || widget.shopId.isEmpty || widget.taskSnapshot != null) {
      return;
    }
    _updateSplitState(() {
      _tasksLoading = true;
      _tasksFailed = false;
      _taskSnapshot = null;
    });
    try {
      final access = await ShopTaskCenterService.instance.loadAccess(
        widget.shopId,
      );
      if (!mounted || generation != _taskGeneration) return;
      final binding = ShopTaskCenterService.instance.openBinding(
        shopId: widget.shopId,
        canViewBookings: access.canViewBookings,
        canFillDailyCare: false,
        canManageDevices: access.canManageDevices,
      );
      _taskBinding = binding;
      _taskSubscription = binding.snapshots.listen(
        (snapshot) {
          if (!mounted || generation != _taskGeneration) return;
          _updateSplitState(() {
            _taskSnapshot = snapshot;
            _tasksLoading = false;
          });
        },
        onError: (Object error) {
          if (!mounted || generation != _taskGeneration) return;
          _updateSplitState(() {
            _tasksFailed = true;
            _tasksLoading = false;
          });
        },
      );
    } catch (_) {
      if (!mounted || generation != _taskGeneration) return;
      _updateSplitState(() {
        _tasksFailed = true;
        _tasksLoading = false;
      });
    }
  }

  bool _matches(String value) => _query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .every((word) => value.toLowerCase().contains(word));

  List<OperationsRoom> get _rooms => data.rooms.where((room) {
    final facts = data.day(room, data.date);
    if (_type != '全部' && room.type != _type) return false;
    if (!_matches('${room.name} ${room.type} ${facts.pets}')) return false;
    return switch (_filter) {
      '需處理' => data.tasks.any(
        (task) =>
            task.roomId == room.id &&
            task.state != OperationsTaskState.completed,
      ),
      '入住中' => const [
        'checked_in',
        'daycare_checked_in',
      ].contains(facts.status.presentation.value),
      '空房' =>
        facts.status.presentation.value == 'available' &&
            !facts.status.isHistory,
      '清潔中' => facts.status.presentation.value == 'cleaning',
      _ => true,
    };
  }).toList();

  OperationsRoom? get _selected {
    final rooms = _rooms;
    if (rooms.isEmpty) return null;
    return rooms.firstWhere(
      (room) => room.id == widget.selectedRoomId,
      orElse: () => rooms.first,
    );
  }

  Widget _title(String text, IconData icon, {Widget? action}) => Row(
    children: [
      Icon(icon, color: opsBlue, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: opsInk,
          ),
        ),
      ),
      ?action,
    ],
  );
}
