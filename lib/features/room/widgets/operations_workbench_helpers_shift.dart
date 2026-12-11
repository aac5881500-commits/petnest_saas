part of 'operations_workbench.dart';

extension _OperationsWorkbenchShift on _OperationsWorkbenchState {
  List<_ShiftEntry> _shiftEntries() {
    final entries = <_ShiftEntry>[
      for (final task in data.tasks)
        (
          time: task.time,
          title: task.title,
          room: task.roomName,
          pets: task.pets,
          category: switch (task.group) {
            OperationsTaskGroup.arrivals => '入退房',
            OperationsTaskGroup.housekeeping => '房務',
            OperationsTaskGroup.care => '回報',
          },
          action: task.action,
          icon: switch (task.group) {
            OperationsTaskGroup.arrivals => Icons.swap_horiz,
            OperationsTaskGroup.housekeeping =>
              Icons.cleaning_services_outlined,
            OperationsTaskGroup.care => Icons.assignment_outlined,
          },
          attention: task.group == OperationsTaskGroup.housekeeping,
          complete:
              task.state == OperationsTaskState.completed ||
              (task.group == OperationsTaskGroup.arrivals &&
                  task.state == OperationsTaskState.active),
          run: () {
            if (task.booking != null &&
                task.order == 1 &&
                widget.onOrderDeparture != null) {
              widget.onOrderDeparture!(task.booking!);
            } else {
              _runTask(task);
            }
          },
        ),
    ];
    final day = opsDateKey(data.date);
    final now = DateTime.now();
    for (final order in data.bookings) {
      if (StayServiceEnd.endedOnDay(order.data, data.date)) continue;
      if (widget.canManageOrder?.call(order.data) != true) continue;
      final room = '${order.data['roomName'] ?? '待分房'}';
      final rawMedication = order.data['medication'];
      final legacy = order.data['medicationRequest'];
      final review = rawMedication is Map
          ? rawMedication['state']
          : legacy is Map && legacy.isNotEmpty
          ? 'pending_shop'
          : null;
      if (data.isToday &&
          review == 'pending_shop' &&
          const {
            'pending',
            'confirmed',
            'checked_in',
          }.contains(order.data['status'])) {
        entries.add((
          time: '—',
          title: '用藥安排待確認',
          room: room,
          pets: opsPets(order.data),
          category: '用藥',
          action: '查看用藥交接',
          icon: Icons.medication_outlined,
          attention: true,
          complete: false,
          run: () => _openTaskPage(
            (_) => MedicationTaskPage.arrangement(
              shopId: widget.shopId,
              bookingId: order.id,
            ),
          ),
        ));
      }
      for (final task in BookingMedicationTask.fromBooking(order.data)) {
        if (BookingMedicationTask.dateKey(
              BookingMedicationTask.taipei(task.scheduledAt),
            ) !=
            day) {
          continue;
        }
        if (!task.pending && !task.finished) continue;
        entries.add((
          time: BookingMedicationTask.timeLabel(task.scheduledAt),
          title: task.types.isEmpty ? '用藥' : task.types,
          room: room,
          pets: task.pet,
          category: '用藥',
          action: task.pending ? '登記用藥' : '查看紀錄',
          icon: Icons.medication_outlined,
          attention: task.pending && !task.scheduledAt.isAfter(now),
          complete: !task.pending,
          run: () => openCareReportResult(
            context,
            shopId: widget.shopId,
            bookingId: order.id,
            taskId: task.id,
            medication: true,
          ),
        ));
      }
      for (final task in BookingServiceTask.fromBooking(order.data)) {
        if (task.day != day) continue;
        entries.add((
          time: BookingMedicationTask.timeLabel(task.scheduledAt),
          title: task.title,
          room: room,
          pets: task.pet,
          category: '陪玩／服務',
          action: task.pending ? '登記照護' : '查看紀錄',
          icon: Icons.pets_outlined,
          attention: task.pending && !task.scheduledAt.isAfter(now),
          complete: !task.pending,
          run: () => openCareReportResult(
            context,
            shopId: widget.shopId,
            bookingId: order.id,
            taskId: task.id,
            medication: false,
          ),
        ));
      }
    }
    if (data.isToday) {
      for (final item
          in (widget.taskSnapshot ?? _taskSnapshot)?.items ??
              <ShopTaskItem>[]) {
        if (item.type != ShopTaskType.booking &&
            item.type != ShopTaskType.cameraShare) {
          continue;
        }
        final camera = item.type == ShopTaskType.cameraShare;
        entries.add((
          time: '—',
          title: '${item.title} · ${item.subtitle}',
          room: '${item.metadata['roomName'] ?? ''}',
          pets: '${item.metadata['petNames'] ?? ''}',
          category: camera ? '攝影機申請' : '新預約',
          action: camera ? '處理申請' : '確認預約',
          icon: camera ? Icons.videocam_outlined : Icons.receipt_long_outlined,
          attention: true,
          complete: false,
          run: () {
            if (!item.canOpen) return;
            if (camera) {
              openShopCameraAccessRequest(context, item);
            } else {
              _openTaskPage(
                (_) => AdminBookingRouteGate(bookingId: item.targetId),
              );
            }
          },
        ));
      }
    }
    entries.sort((a, b) => a.time.compareTo(b.time));
    return entries;
  }

  Widget _shift() => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 900;
      final allEntries = _shiftEntries();
      final rooms =
          allEntries
              .map((entry) => entry.room.trim())
              .where((room) => room.isNotEmpty)
              .toSet()
              .toList()
            ..sort((a, b) => a.compareTo(b));
      final selectedRoom = rooms.contains(_shiftRoom) ? _shiftRoom : null;
      final reportsOnly =
          _shiftCategories.length == 1 && _shiftCategories.contains('回報');
      final times =
          allEntries
              .where(
                (entry) =>
                    entry.category != '回報' &&
                    (_shiftCategories.isEmpty ||
                        _shiftCategories.contains(entry.category)),
              )
              .map((entry) => entry.time)
              .toSet()
              .toList()
            ..sort();
      final selectedTime = times.contains(_shiftTime) ? _shiftTime : null;
      final scopedEntries = allEntries
          .where(
            (entry) =>
                (selectedRoom == null || entry.room.trim() == selectedRoom) &&
                (entry.category == '回報' ||
                    selectedTime == null ||
                    entry.time == selectedTime),
          )
          .toList();
      final entries = scopedEntries
          .where(
            (entry) =>
                _shiftCategories.isEmpty ||
                _shiftCategories.contains(entry.category),
          )
          .toList();
      final colors = Theme.of(context).colorScheme;
      final attention = entries.where((e) => e.attention && !e.complete).length;
      final upcoming = entries.where((e) => !e.attention && !e.complete).length;
      final completed = entries.where((e) => e.complete).length;

      Widget metric(String label, int count, Color tone) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: .055),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: tone.withValues(alpha: .15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 21,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: tone,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: opsMuted),
              ),
            ],
          ),
        ),
      );

      Widget taskRow(_ShiftEntry entry, String group, int index) {
        final tone = entry.complete
            ? const Color(0xFF34795A)
            : entry.attention
            ? const Color(0xFFAE651D)
            : colors.primary;
        final location = Wrap(
          spacing: 7,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (entry.room.trim().isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECF1FA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '房間 ${entry.room}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: opsInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (entry.pets.trim().isNotEmpty)
              Text(
                entry.pets,
                style: const TextStyle(
                  fontSize: 13,
                  color: opsInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        );
        return InkWell(
          key: ValueKey('shift-row-$group-$index'),
          onTap: widget.busy ? null : entry.run,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 51,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    children: [
                      if (entry.category != '回報')
                        Text(
                          entry.time == '—' ? '未定時' : entry.time,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: tone,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Icon(entry.icon, size: 15, color: tone),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Tooltip(
                    message: '${entry.title}・${entry.room}・${entry.pets}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: opsInk,
                          ),
                        ),
                        if (!wide) ...[const SizedBox(height: 6), location],
                      ],
                    ),
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 16),
                  Expanded(child: location),
                ],
                const SizedBox(width: 6),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 38),
                    backgroundColor: entry.complete
                        ? null
                        : colors.primary.withValues(alpha: .07),
                    textStyle: TextStyle(
                      fontFamily: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: widget.busy ? null : entry.run,
                  child: Text(entry.action),
                ),
              ],
            ),
          ),
        );
      }

      Widget group(
        String title,
        bool Function(bool, bool) include, {
        bool collapsed = false,
      }) {
        final items = entries
            .where((entry) => include(entry.attention, entry.complete))
            .toList();
        if (items.isEmpty) return const SizedBox.shrink();
        final tone = collapsed
            ? const Color(0xFF34795A)
            : title == '需要處理'
            ? const Color(0xFFAE651D)
            : colors.primary;
        final heading = Row(
          children: [
            Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                color: tone,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: opsInk,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${items.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: tone,
                ),
              ),
            ),
          ],
        );
        final rows = <Widget>[
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 77, endIndent: 14),
            taskRow(items[i], title, i),
          ],
        ];
        return Card(
          key: ValueKey('shift-group-$title'),
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: opsLine),
          ),
          child: collapsed
              ? ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: heading,
                  children: rows,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 9),
                      child: heading,
                    ),
                    const Divider(height: 1),
                    ...rows,
                  ],
                ),
        );
      }

      final queue = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          group('需要處理', (attention, complete) => attention && !complete),
          group('今日行程', (attention, complete) => !attention && !complete),
          if (entries.isEmpty &&
              (_shiftCategories.isNotEmpty ||
                  selectedRoom != null ||
                  selectedTime != null))
            const OperationsSurface(child: Text('沒有符合篩選條件的行程'))
          else if (!entries.any((entry) => !entry.complete))
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: OperationsSurface(
                child: Row(
                  children: [
                    Icon(Icons.task_alt, color: Color(0xFF34795A)),
                    SizedBox(width: 10),
                    Expanded(child: Text('這一天沒有待處理的行程')),
                  ],
                ),
              ),
            ),
          group('已完成', (_, complete) => complete, collapsed: true),
        ],
      );
      return ColoredBox(
        color: opsBackground,
        child: ListView(
          key: const PageStorageKey('today-care-overview-scroll'),
          padding: EdgeInsets.all(wide ? 22 : 12),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OperationsSurface(
                      padding: EdgeInsets.all(wide ? 18 : 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data.isToday ? '今日照護' : '照護行程',
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                        color: opsInk,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      '統一查看照護、入退房、房務與待處理申請',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: opsMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: widget.busy ? null : _pickDate,
                                icon: const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 15,
                                ),
                                label: Text(
                                  '${data.date.year}/${opsShortDate(data.date)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final category in const [
                                '全部類型',
                                '用藥',
                                '陪玩／服務',
                                '回報',
                                '入退房',
                                '房務',
                                '新預約',
                                '攝影機申請',
                              ])
                                FilterChip(
                                  key: ValueKey('shift-category-$category'),
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '$category ${category == '全部類型' ? scopedEntries.length : scopedEntries.where((entry) => entry.category == category).length}',
                                  ),
                                  selected: category == '全部類型'
                                      ? _shiftCategories.isEmpty
                                      : _shiftCategories.contains(category),
                                  onSelected: (selected) =>
                                      _updateSplitState(() {
                                        if (category == '全部類型') {
                                          _shiftCategories.clear();
                                        } else if (selected) {
                                          _shiftCategories.add(category);
                                        } else {
                                          _shiftCategories.remove(category);
                                        }
                                        if (_shiftCategories.length == 1 &&
                                            _shiftCategories.contains('回報')) {
                                          _shiftTime = null;
                                        }
                                      }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_shiftCategories.isEmpty ? '全部照護（可多選）' : '已選 ${_shiftCategories.length} 類'} · 共 ${entries.length} 項 · 待辦 ${entries.where((entry) => !entry.complete).length} 項',
                            key: const ValueKey('shift-selection-summary'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: opsMuted,
                            ),
                          ),
                          if (rooms.length > 1 ||
                              (!reportsOnly && times.isNotEmpty)) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (rooms.length > 1)
                                  DropdownMenu<String>(
                                    key: const ValueKey('shift-room-filter'),
                                    width: 140,
                                    initialSelection: selectedRoom ?? '',
                                    label: const Text('篩選房間'),
                                    dropdownMenuEntries: [
                                      const DropdownMenuEntry(
                                        value: '',
                                        label: '全部房間',
                                      ),
                                      for (final room in rooms)
                                        DropdownMenuEntry(
                                          value: room,
                                          label: room,
                                        ),
                                    ],
                                    onSelected: (room) => _updateSplitState(
                                      () => _shiftRoom = room,
                                    ),
                                  ),
                                if (!reportsOnly && times.isNotEmpty)
                                  DropdownMenu<String>(
                                    key: const ValueKey('shift-time-filter'),
                                    width: 140,
                                    initialSelection: selectedTime ?? '',
                                    label: const Text('篩選時段'),
                                    dropdownMenuEntries: [
                                      const DropdownMenuEntry(
                                        value: '',
                                        label: '全部時段',
                                      ),
                                      for (final time in times)
                                        DropdownMenuEntry(
                                          value: time,
                                          label: time == '—' ? '未定時' : time,
                                        ),
                                    ],
                                    onSelected: (time) => _updateSplitState(
                                      () => _shiftTime = time,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              metric(
                                '需要處理',
                                attention,
                                const Color(0xFFAE651D),
                              ),
                              const SizedBox(width: 8),
                              metric('今日行程', upcoming, colors.primary),
                              const SizedBox(width: 8),
                              metric('已完成', completed, const Color(0xFF34795A)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (data.isToday &&
                        (_tasksLoading ||
                            _tasksFailed ||
                            (widget.taskSnapshot ?? _taskSnapshot)?.hasError ==
                                true ||
                            (widget.taskSnapshot ?? _taskSnapshot)
                                    ?.bookingLoading ==
                                true ||
                            (widget.taskSnapshot ?? _taskSnapshot)
                                    ?.cameraLoading ==
                                true ||
                            (widget.taskSnapshot ?? _taskSnapshot)
                                    ?.settingsLoading ==
                                true ||
                            ((widget.taskSnapshot ?? _taskSnapshot)
                                        ?.settingsErrorCode ??
                                    '')
                                .isNotEmpty ||
                            ((widget.taskSnapshot ?? _taskSnapshot)
                                        ?.bookingErrorCode ??
                                    '')
                                .isNotEmpty ||
                            ((widget.taskSnapshot ?? _taskSnapshot)
                                        ?.cameraErrorCode ??
                                    '')
                                .isNotEmpty))
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text('預約／攝影機申請正在載入，或部分資料尚未取得。'),
                            ),
                            TextButton(
                              onPressed: _loadUnifiedTasks,
                              child: const Text('重新整理'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    queue,
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
