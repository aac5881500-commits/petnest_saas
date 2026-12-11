part of 'operations_workbench.dart';

extension _OperationsWorkbenchOverview on _OperationsWorkbenchState {
  List<Widget> _stats({bool compact = false}) {
    final tasks = data.tasks;
    final checked = data.rooms
        .where(
          (room) => const [
            'checked_in',
            'daycare_checked_in',
          ].contains(data.day(room, data.date).status.presentation.value),
        )
        .length;
    final cleaning = data.rooms
        .where(
          (room) =>
              data.day(room, data.date).status.presentation.value == 'cleaning',
        )
        .length;
    final maintenance = data.rooms
        .where(
          (room) =>
              data.day(room, data.date).status.presentation.value ==
              'maintenance',
        )
        .length;
    final care = data.careItems.where((item) => item.isPendingFill).length;
    final taskMode = widget.view == WorkbenchView.tasks;
    final values = taskMode
        ? [
            (
              Icons.login_outlined,
              '今日抵達',
              tasks.where((task) => task.id.endsWith(':start')).length,
              '筆',
              opsBlue,
            ),
            (
              Icons.logout_outlined,
              '今日離店',
              tasks.where((task) => task.id.endsWith(':end')).length,
              '筆',
              const Color(0xFF9565D5),
            ),
            (
              Icons.cleaning_services_outlined,
              '待清潔',
              cleaning,
              '房',
              data.palette.color('cleaning'),
            ),
            (
              Icons.edit_note_outlined,
              '待填回報',
              care,
              '場',
              const Color(0xFFED8A20),
            ),
          ]
        : [
            (
              Icons.hotel_outlined,
              '入住中',
              checked,
              '房',
              data.palette.color('checked_in'),
            ),
            (
              Icons.cleaning_services_outlined,
              '待清潔',
              cleaning,
              '房',
              data.palette.color('cleaning'),
            ),
            (
              widget.view == WorkbenchView.timeline
                  ? Icons.build_outlined
                  : Icons.assignment_outlined,
              widget.view == WorkbenchView.timeline ? '維修中' : '房務待辦',
              widget.view == WorkbenchView.timeline
                  ? maintenance
                  : tasks
                        .where(
                          (task) =>
                              task.group == OperationsTaskGroup.housekeeping,
                        )
                        .length,
              '項',
              widget.view == WorkbenchView.timeline
                  ? data.palette.color('maintenance')
                  : const Color(0xFF9160CE),
            ),
            (
              Icons.edit_note_outlined,
              '待填回報',
              care,
              '場',
              const Color(0xFFED8A20),
            ),
          ];
    return [
      for (final stat in values)
        OperationsSurface(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 18,
            vertical: compact ? 10 : 15,
          ),
          child: Row(
            children: [
              Icon(stat.$1, color: stat.$5, size: compact ? 20 : 25),
              SizedBox(width: compact ? 8 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      !data.isToday && stat.$2.startsWith('今日')
                          ? stat.$2.replaceFirst('今日', '當日')
                          : stat.$2,
                      style: const TextStyle(color: opsMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${stat.$3}',
                          style: TextStyle(
                            color: stat.$5,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          stat.$4,
                          style: TextStyle(color: stat.$5, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _statsRow() => LayoutBuilder(
    builder: (context, box) {
      final stats = _stats(compact: box.maxWidth < 700);
      final columns = box.maxWidth < 700 ? 2 : 4;
      final width = (box.maxWidth - 12 * (columns - 1)) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          for (final stat in stats) SizedBox(width: width, child: stat),
        ],
      );
    },
  );

  Widget _searchBox({double? width}) => SizedBox(
    width: width,
    child: TextField(
      controller: _search,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: '搜尋房號、寵物或訂單',
        hintStyle: const TextStyle(color: opsMuted),
        prefixIcon: const Icon(Icons.search, size: 19),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: '清除搜尋',
                icon: const Icon(Icons.close, size: 16),
                onPressed: () {
                  _search.clear();
                  _updateSplitState(() => _query = '');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFFAFBFE),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: opsLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: opsBlue),
        ),
      ),
      onChanged: (value) => _updateSplitState(() => _query = value),
    ),
  );

  Widget _toolbar() => OperationsSurface(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: LayoutBuilder(
      builder: (context, box) {
        final controls = <Widget>[
          _action(
            '${data.date.year}/${opsShortDate(data.date)}',
            _pickDate,
            icon: Icons.calendar_month_outlined,
          ),
          IconButton(
            tooltip: box.maxWidth < 700 ? '上一天' : '上一週',
            onPressed: widget.busy
                ? null
                : () => widget.onDateSelected(
                    data.date.subtract(
                      Duration(days: box.maxWidth < 700 ? 1 : 7),
                    ),
                  ),
            icon: const Icon(Icons.chevron_left),
          ),
          _action(
            '今天',
            () => widget.onDateSelected(data.today),
            icon: Icons.today_outlined,
          ),
          IconButton(
            tooltip: box.maxWidth < 700 ? '下一天' : '下一週',
            onPressed: widget.busy
                ? null
                : () => widget.onDateSelected(
                    data.date.add(Duration(days: box.maxWidth < 700 ? 1 : 7)),
                  ),
            icon: const Icon(Icons.chevron_right),
          ),
          if (widget.view == WorkbenchView.timeline) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('週')),
                ButtonSegment(value: true, label: Text('月')),
              ],
              selected: {_monthTimeline},
              onSelectionChanged: (values) =>
                  _updateSplitState(() => _monthTimeline = values.first),
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
            ),
          ],
          if (box.maxWidth > 900) const SizedBox(width: 12),
          for (final filter in ['全部', '需處理', '入住中', '空房'])
            ChoiceChip(
              label: Text(filter, style: const TextStyle(fontSize: 12)),
              selected: _filter == filter,
              selectedColor: const Color(0xFFE9EAFD),
              side: BorderSide(
                color: _filter == filter ? const Color(0xFFDADAF7) : opsLine,
              ),
              backgroundColor: Colors.white,
              onSelected: (_) => _updateSplitState(() => _filter = filter),
            ),
          PopupMenuButton<String>(
            tooltip: '更多篩選',
            initialValue: _type,
            onSelected: (value) => _updateSplitState(() => _type = value),
            itemBuilder: (_) => [
              for (final type in [
                '全部',
                ...data.rooms.map((room) => room.type).toSet(),
              ])
                CheckedPopupMenuItem(
                  value: type,
                  checked: _type == type,
                  child: Text(type == '全部' ? '全部房型' : type),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _type == '全部' ? '房型篩選' : _type,
                    style: const TextStyle(color: opsMuted, fontSize: 12),
                  ),
                  const Icon(Icons.expand_more, size: 17),
                ],
              ),
            ),
          ),
          if (widget.onCamera != null)
            _action('攝影機分享申請', widget.onCamera, icon: Icons.videocam_outlined),
          if (widget.settings != null) widget.settings!,
        ];
        if (box.maxWidth < 700) {
          return Column(
            key: const ValueKey('mobile-room-toolbar'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.view != WorkbenchView.timeline) ...[
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    controls[0],
                    controls[1],
                    controls[3],
                    controls[2],
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: opsLine),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: controls.skip(4).toList(),
              ),
            ],
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: controls,
        );
      },
    ),
  );
}
