part of 'medication_widgets.dart';

class BookingMedicationRequestSection extends StatefulWidget {
  const BookingMedicationRequestSection({
    super.key,
    required this.theme,
    required this.pets,
    required this.startDate,
    required this.endDate,
    required this.setting,
    required this.initial,
    required this.onChanged,
    this.preventPastTimes = false,
    this.currentTime,
  });

  final bool preventPastTimes;
  final DateTime Function()? currentTime;
  final HomeThemeModel theme;
  final DateTime startDate, endDate;
  final List<Map<String, dynamic>> pets;
  final Map<String, dynamic> setting, initial;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<BookingMedicationRequestSection> createState() =>
      _BookingMedicationRequestSectionState();
}

class _MedicationDraftDetails {
  String name = '', dose = '', note = '';
}

class _MedicationDraftItem {
  _MedicationDraftItem(this.id, this.petId);

  final int id;
  final String petId;
  final dates = <String, List<String>>{};
  List<String> commonTimes = [];
  final types = <String>{};
  final details = <String, _MedicationDraftDetails>{};

  Iterable<Map<String, dynamic>> toPreferences() sync* {
    if (types.isEmpty) {
      yield _preference(null);
    } else {
      for (final type in types) {
        yield _preference(type);
      }
    }
  }

  Map<String, dynamic> _preference(String? type) {
    final info = details[type];
    final name = info?.name.trim() ?? '';
    final dose = info?.dose.trim() ?? '';
    final note = info?.note.trim() ?? '';
    return {
      'petId': petId,
      'dates': [
        for (final date in dates.keys.toList()..sort())
          {'date': date, 'times': List<String>.of(dates[date]!)},
      ],
      'types': [?type],
      if (name.trim().isNotEmpty) 'name': name.trim(),
      if (dose.trim().isNotEmpty) 'dose': dose.trim(),
      if (note.isNotEmpty) 'note': note,
    };
  }
}

class _BookingMedicationRequestSectionState
    extends State<BookingMedicationRequestSection> {
  DateTime get _now => widget.currentTime?.call() ?? DateTime.now();
  List<String> _future(String date, Iterable<String> times) =>
      widget.preventPastTimes
      ? CustomerScheduleCutoff.futureTimes(date, times, now: _now)
      : times.toList();
  bool _daySelectable(String date, List<String> common) =>
      !widget.preventPastTimes ||
      _future(date, common.isEmpty ? _availableTimes() : common).isNotEmpty;
  String _dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  List<DateTime> get _stayDates {
    final first = DateUtils.dateOnly(widget.startDate);
    final last = DateUtils.dateOnly(widget.endDate);
    return [
      for (
        var day = first;
        !day.isAfter(last);
        day = DateTime(day.year, day.month, day.day + 1)
      )
        day,
    ];
  }

  int _nextItemId = 0;
  late final _items = _restoreItems();

  int get _itemCount => _items.fold(
    0,
    (totalItems, item) =>
        totalItems + (item.types.isEmpty ? 1 : item.types.length),
  );

  List<_MedicationDraftItem> _restoreItems() {
    final items = <_MedicationDraftItem>[];
    final availableDates = _stayDates.map(_dateKey).toSet();
    final pets = widget.pets.map(medPetId).toSet();
    final savedCommonTimes = widget.initial['commonTimes'];
    final preferences = medList(widget.initial['preferences']);
    final sizes = widget.initial['arrangementSizes'];
    var offset = 0;
    for (var group = 0; offset < preferences.length; group++) {
      final size = sizes is List && group < sizes.length && sizes[group] is int
          ? (sizes[group] as int).clamp(1, preferences.length - offset)
          : 1;
      final entries = preferences.sublist(offset, offset + size);
      offset += size;
      final first = entries.first;
      final petId = first['petId'];
      if (petId is! String || !pets.contains(petId)) continue;
      final item = _MedicationDraftItem(_nextItemId++, petId);
      for (final entry in entries) {
        for (final type
            in (entry['types'] as List? ?? []).whereType<String>()) {
          item.types.add(type);
          item.details[type] = _MedicationDraftDetails()
            ..name = entry['name'] as String? ?? ''
            ..dose = entry['dose'] as String? ?? ''
            ..note = entry['note'] as String? ?? '';
        }
      }
      for (final day in _datedMedicationTimes(first)) {
        if (availableDates.contains(day['date'])) {
          item.dates[day['date'] as String] = _medTimes(day);
        }
      }
      final savedTimes = switch (savedCommonTimes) {
        List times when group < times.length => times[group],
        Map times => times[petId],
        _ => null,
      };
      item.commonTimes = savedTimes is List
          ? savedTimes.whereType<String>().toList()
          : item.dates.values.firstOrNull?.toList() ?? [];
      items.add(item);
    }
    return items;
  }

  @override
  void didUpdateWidget(covariant BookingMedicationRequestSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pets = widget.pets.map(medPetId).toSet();
    _items.removeWhere((item) => !pets.contains(item.petId));
  }

  bool get _allowsMultipleTypes =>
      widget.setting['allowMultipleTypesPerArrangement'] != false;

  List<String> get _allowedTypes => (widget.setting['types'] as List? ?? [])
      .whereType<String>()
      .where(medicationTypes.containsKey)
      .toSet()
      .toList();

  Widget _estimate(TextStyle style, List<String> available) {
    if (_items.isEmpty ||
        _items.any((item) => _itemError(item, available) != null)) {
      return const SizedBox.shrink();
    }
    final mode = widget.setting['mode'];
    final total = medicationPreferenceAmount(
      widget.setting,
      _preferences,
      _stayDates.length - 1,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mode == 'free')
            Text('用藥預估 NT\$ 0（免費）', style: style)
          else if (total == null)
            Text(
              mode == 'quote' ? '用藥費由店家評估後報價' : '超出每日包含次數，由店家另行報價',
              style: style,
            )
          else
            Text(
              '用藥預估小計 NT\$ $total',
              style: style.copyWith(fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }

  String _arrangementTypes(_MedicationDraftItem item) => item.types
      .map((type) {
        final label = medicationTypes[type] ?? type;
        final name = item.details[type]?.name.trim() ?? '';
        return name.isEmpty ? label : '$label（$name）';
      })
      .join('、');

  String? _itemError(_MedicationDraftItem item, List<String> available) {
    if (!_allowsMultipleTypes && item.types.length > 1) {
      return '本店每筆安排限選一種類型，請重新選擇。';
    }
    if (item.commonTimes.isEmpty &&
        !item.dates.values.any((times) => times.isNotEmpty)) {
      return '請先選擇用藥時間';
    }
    if (item.types.isEmpty) return '請至少選一種用藥類型';
    if (!item.types.every(_allowedTypes.contains)) {
      return '店家接受的用藥類型已變更，請重新選擇';
    }
    if (item.dates.isEmpty) return '請先選擇需要用藥的日期';
    if (item.dates.values.any((times) => times.isEmpty)) {
      return '請為每個已選日期選擇至少一個時段';
    }
    if (item.dates.entries.any(
      (day) => day.value.any((time) => !available.contains(time)),
    )) {
      return '照護時段已變更，請重新選擇';
    }
    if (widget.preventPastTimes) {
      final expired = CustomerScheduleCutoff.expiredMedication(
        item.toPreferences(),
        now: _now,
      );
      if (expired != null) return expired;
    }
    return null;
  }

  List<String> _availableTimes() {
    final windows = medList(widget.setting['windows']);
    final times = <String>[];
    for (var minute = 0; minute < 24 * 60; minute += 30) {
      final hour = (minute ~/ 60).toString().padLeft(2, '0');
      final time = '$hour:${minute % 60 == 0 ? '00' : '30'}';
      if (_withinWindow(time, windows)) times.add(time);
    }
    return times;
  }

  bool _withinWindow(String time, List<Map<String, dynamic>> windows) =>
      windows.any(
        (window) =>
            time.compareTo('${window['start']}') >= 0 &&
            time.compareTo('${window['end']}') <= 0,
      );

  void _setCommonTimes(_MedicationDraftItem item, List<String> times) {
    final dates = item.dates;
    for (final date in dates.keys.toList()) {
      if (dates.length == 1 ||
          listEquals(dates[date], item.commonTimes) ||
          listEquals(dates[date], _future(date, item.commonTimes))) {
        dates[date] = _future(date, times);
      }
    }
    item.commonTimes = times;
  }

  List<Map<String, dynamic>> get _preferences => [
    for (final item in _items) ...item.toPreferences(),
  ];

  void _change(VoidCallback edit) {
    setState(edit);
    widget.onChanged({
      'preferences': _preferences,
      'arrangementSizes': [
        for (final item in _items) item.types.isEmpty ? 1 : item.types.length,
      ],
      'commonTimes': [
        for (final item in _items) List<String>.of(item.commonTimes),
      ],
    });
  }

  Widget _handoverFields(
    _MedicationDraftItem item,
    String type,
    TextStyle style,
  ) {
    final info = item.details.putIfAbsent(type, _MedicationDraftDetails.new);
    return Column(
      key: ValueKey(type),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (item.types.length > 1)
          Text(medicationTypes[type] ?? type, style: style),
        for (final (label, value, limit, update)
            in <(String, String, int, ValueChanged<String>)>[
              ('藥名', info.name, 100, (value) => info.name = value),
              ('每次用量', info.dose, 100, (value) => info.dose = value),
              ('注意事項', info.note, 500, (value) => info.note = value),
            ])
          TextFormField(
            key: PageStorageKey<String>('$type-$label'),
            initialValue: value,
            maxLength: limit,
            decoration: InputDecoration(labelText: label, counterText: ''),
            onChanged: update,
          ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _timePicker(
    String label,
    List<String> times,
    List<String> available,
    OutlinedBorder shape,
    TextStyle style,
    ValueChanged<List<String>> onChanged, {
    String? date,
  }) {
    final theme = widget.theme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(label, style: style),
          if (times.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final time in times)
                  InputChip(
                    label: Text(time, style: style),
                    shape: shape,
                    backgroundColor: theme.backgroundColor,
                    deleteIconColor: theme.primaryColor,
                    onDeleted: () =>
                        onChanged(times.where((item) => item != time).toList()),
                  ),
              ],
            ),
          if (times.length < 12 &&
              available.any((time) => !times.contains(time)))
            DropdownButtonHideUnderline(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: theme.backgroundColor,
                  shape: shape,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButton<String>(
                    isExpanded: true,
                    menuMaxHeight: 290,
                    dropdownColor: theme.cardColor,
                    style: style,
                    hint: Text(times.isEmpty ? '選擇時間' : '再加一個時間', style: style),
                    items: [
                      for (final time in available)
                        if (!times.contains(time))
                          DropdownMenuItem(
                            value: time,
                            enabled: date == null
                                ? !widget.preventPastTimes ||
                                      _stayDates.any(
                                        (d) => _future(_dateKey(d), [
                                          time,
                                        ]).isNotEmpty,
                                      )
                                : _future(date, [time]).isNotEmpty,
                            child: Text(time),
                          ),
                    ],
                    onChanged: (time) {
                      if (time == null) return;
                      onChanged([...times, time]..sort());
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _dateSummary(Iterable<String> dates) =>
      (dates.toList()..sort()).map(_shortMedicationDate).join('、');

  String _scheduleSummary(_MedicationDraftItem item) {
    final groups = <String, List<String>>{};
    for (final date in item.dates.keys.toList()..sort()) {
      groups.putIfAbsent(item.dates[date]!.join('、'), () => []).add(date);
    }
    return groups.entries
        .map((group) => '${group.key} · ${_dateSummary(group.value)}')
        .join('；');
  }

  Future<void> _editArrangement(
    Map<String, dynamic> pet, {
    _MedicationDraftItem? original,
  }) async {
    final petId = medPetId(pet);
    final draft = _MedicationDraftItem(original?.id ?? _nextItemId++, petId);
    if (original != null) {
      draft.commonTimes = List.of(original.commonTimes);
      draft.types.addAll(original.types);
      for (final day in original.dates.entries) {
        draft.dates[day.key] = List.of(day.value);
      }
      for (final detail in original.details.entries) {
        draft.details[detail.key] = _MedicationDraftDetails()
          ..name = detail.value.name
          ..dose = detail.value.dose
          ..note = detail.value.note;
      }
    }
    final dates = draft.dates;
    final available = _availableTimes();
    final allowedTypes = _allowedTypes;
    final capacity = 20 - _itemCount + (original?.types.length ?? 0);
    final theme = widget.theme;
    final style = TextStyle(color: theme.textColor, fontSize: 14);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: theme.cardBorderColor),
    );
    final checkIn = _dateKey(widget.startDate);
    final checkout = _dateKey(widget.endDate);
    final stayDays = _stayDates
        .map(_dateKey)
        .where((date) => date != checkout)
        .toList();
    String? section, editingDate, error;

    StateSetter? refresh;
    final ticker = widget.preventPastTimes
        ? Timer.periodic(
            const Duration(seconds: 1),
            (_) => refresh?.call(() {}),
          )
        : null;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          refresh = update;
          void change(VoidCallback edit) => update(() {
            edit();
            error = null;
          });

          Widget field(String id, String label, String value, Widget content) {
            final expanded = section == id;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: theme.backgroundColor,
                  shape: shape,
                  child: InkWell(
                    customBorder: shape,
                    onTap: () => change(() => section = expanded ? null : id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 56,
                            child: Text(
                              label,
                              style: style.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              value,
                              style: style,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            expanded ? Icons.expand_less : Icons.chevron_right,
                            color: theme.textColor,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
                    child: content,
                  ),
              ],
            );
          }

          final dayKeys = dates.keys.toList()..sort();
          final editDay = dates.containsKey(editingDate)
              ? editingDate
              : dayKeys.where((date) => dates[date]!.isEmpty).firstOrNull ??
                    dayKeys.firstOrNull;
          final commonTimes = widget.preventPastTimes
              ? draft.commonTimes
              : dates.length == 1
              ? dates.values.single
              : draft.commonTimes;
          final eligibleStayDays = stayDays
              .where((d) => _daySelectable(d, draft.commonTimes))
              .toList();
          final allStayDays =
              eligibleStayDays.isNotEmpty &&
              eligibleStayDays.every(dates.containsKey);

          return AlertDialog(
            backgroundColor: theme.cardColor,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 20,
            ),
            scrollable: true,
            titlePadding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
            title: Row(
              children: [
                const SizedBox(width: 36),
                Expanded(
                  child: Column(
                    children: [
                      Text("${pet['name'] ?? '貓咪'}", style: style),
                      Text(
                        original == null ? '新增用藥安排' : '編輯用藥安排',
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '關閉',
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: Icon(Icons.close, color: theme.textColor),
                ),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  field(
                    'time',
                    '時間',
                    commonTimes.isEmpty ? '選擇時間' : commonTimes.join('、'),
                    _timePicker(
                      '可選多個時間',
                      commonTimes,
                      available,
                      shape,
                      style,
                      (times) => change(() => _setCommonTimes(draft, times)),
                    ),
                  ),
                  field(
                    'types',
                    '用藥',
                    draft.types.isEmpty ? '選擇用藥類型' : _arrangementTypes(draft),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text(
                          _allowsMultipleTypes ? '可複選用藥類型' : '每筆安排限選一種',
                          style: style,
                        ),
                        Text(
                          [
                                'visit',
                                'day',
                                'night',
                              ].contains(widget.setting['mode'])
                              ? _medCountRule(widget.setting)
                              : medRule(widget.setting),
                          style: style.copyWith(fontSize: 12),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final type in {
                              ...allowedTypes,
                              ...draft.types,
                            })
                              FilterChip(
                                label: Text(
                                  medicationTypes[type] ?? type,
                                  style: style,
                                ),
                                shape: shape,
                                selected: draft.types.contains(type),
                                selectedColor: theme.primaryColor.withValues(
                                  alpha: .15,
                                ),
                                onSelected:
                                    !draft.types.contains(type) &&
                                        (_allowsMultipleTypes
                                            ? draft.types.length >= capacity
                                            : capacity <= 0)
                                    ? null
                                    : (selected) => change(() {
                                        if (selected) {
                                          if (!_allowsMultipleTypes)
                                            draft.types.clear();
                                          draft.types.add(type);
                                        } else {
                                          draft.types.remove(type);
                                        }
                                      }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  field(
                    'dates',
                    '日期',
                    dates.isEmpty ? '選擇適用日期' : _dateSummary(dayKeys),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (stayDays.length > 1)
                              FilterChip(
                                label: const Text('全選住宿日'),
                                shape: shape,
                                selected: allStayDays,
                                onSelected: (selected) => change(() {
                                  for (final date in stayDays.where(
                                    (d) =>
                                        !selected ||
                                        _daySelectable(d, draft.commonTimes),
                                  )) {
                                    if (selected) {
                                      dates.putIfAbsent(
                                        date,
                                        () => _future(date, draft.commonTimes),
                                      );
                                    } else {
                                      dates.remove(date);
                                    }
                                  }
                                }),
                              ),
                            for (final day in _stayDates)
                              FilterChip(
                                label: Text(
                                  _dateKey(day) == checkout
                                      ? '${day.month}/${day.day}（退房日）'
                                      : _dateKey(day) == checkIn
                                      ? '${day.month}/${day.day}（入住日）'
                                      : '${day.month}/${day.day}',
                                  style: style,
                                ),
                                shape: shape,
                                selected: dates.containsKey(_dateKey(day)),
                                selectedColor: theme.primaryColor.withValues(
                                  alpha: .15,
                                ),
                                onSelected:
                                    !_daySelectable(
                                          _dateKey(day),
                                          draft.commonTimes,
                                        ) &&
                                        !dates.containsKey(_dateKey(day))
                                    ? null
                                    : (selected) => change(() {
                                        final date = _dateKey(day);
                                        if (selected) {
                                          dates[date] = _future(
                                            date,
                                            draft.commonTimes,
                                          );
                                        } else {
                                          dates.remove(date);
                                        }
                                      }),
                              ),
                          ],
                        ),
                        if (dates.values.any((times) => times.isEmpty) &&
                            draft.commonTimes.isNotEmpty)
                          Text('部分日期沒有可用時段，請調整時間。', style: style),
                        if (dayKeys.length > 1)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () =>
                                  change(() => section = 'override'),
                              child: const Text('調整個別日期'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (widget.preventPastTimes)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        '已過時間不會套用到該日；其他未來日期仍可使用相同時段。',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  if (dates.containsKey(checkIn) || dates.containsKey(checkout))
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        [
                          if (dates.containsKey(checkIn)) '入住日：請確認用藥時間在辦理入住後。',
                          if (dates.containsKey(checkout)) '退房日：請確認用藥時間在接回貓咪前。',
                        ].join('\n'),
                        style: style.copyWith(fontSize: 12),
                      ),
                    ),
                  if (section == 'override' && editDay != null) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final date in dayKeys)
                          ChoiceChip(
                            label: Text(_shortMedicationDate(date)),
                            selected: editDay == date,
                            onSelected: (_) => change(() => editingDate = date),
                          ),
                      ],
                    ),
                    _timePicker(
                      '${_shortMedicationDate(editDay)}・希望時段',
                      dates[editDay]!,
                      available,
                      shape,
                      style,
                      (times) => change(() => dates[editDay] = times),
                      date: editDay,
                    ),
                    TextButton(
                      onPressed: () => change(
                        () => dates[editDay] = _future(
                          editDay,
                          draft.commonTimes,
                        ),
                      ),
                      child: const Text('恢復共用時段'),
                    ),
                  ],
                  if (draft.types.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => change(
                          () =>
                              section = section == 'details' ? null : 'details',
                        ),
                        child: const Text('藥品資料（選填）'),
                      ),
                    ),
                    if (section == 'details')
                      for (final type in draft.types)
                        _handoverFields(draft, type, style),
                  ],
                  if (error != null)
                    Text(
                      error!,
                      style: style.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: () {
                      final problem = _itemError(draft, available);
                      if (problem != null) {
                        update(() => error = problem);
                      } else {
                        Navigator.pop(dialogContext, 'save');
                      }
                    },
                    child: const Text('儲存安排'),
                  ),
                  if (original != null)
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, 'remove'),
                      child: const Text('移除安排'),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
    ticker?.cancel();
    refresh = null;
    if (!mounted ||
        result == null ||
        !widget.pets.any((pet) => medPetId(pet) == petId)) {
      return;
    }
    _change(() {
      if (result == 'remove') {
        _items.remove(original);
      } else if (original == null) {
        _items.add(draft);
      } else {
        final index = _items.indexOf(original);
        if (index >= 0) _items[index] = draft;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bodyStyle = TextStyle(color: theme.textColor, fontSize: 14);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
      side: BorderSide(color: theme.cardBorderColor),
    );
    final available = _availableTimes();
    final allowedTypes = _allowedTypes;
    final note = (widget.setting['note'] as String? ?? '').trim();
    final pricing = {
      ...widget.setting,
      if (widget.setting['mode'] == 'night') 'mode': 'day',
      'dayRule': 'service_dates',
    };
    if ((available.isEmpty || allowedTypes.isEmpty) && _items.isEmpty) {
      return Text('如需用藥協助，請先聯繫店家。', style: bodyStyle);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final pet in widget.pets) ...[
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: ShapeDecoration(color: theme.cardColor, shape: shape),
            child: Row(
              children: [
                Icon(Icons.pets_outlined, size: 17, color: theme.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "${pet['name'] ?? '貓咪'}",
                    style: bodyStyle.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _itemCount >= 20
                      ? null
                      : () => _editArrangement(pet),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: theme.primaryColor.withValues(alpha: .12),
                    foregroundColor: theme.textColor,
                  ),
                  icon: Icon(Icons.add, size: 18, color: theme.primaryColor),
                  label: const Text('安排用藥'),
                ),
              ],
            ),
          ),
          for (final item in _items.where(
            (item) => item.petId == medPetId(pet),
          ))
            FormField<bool>(
              key: ValueKey(item.id),
              validator: (_) => _itemError(item, available),
              builder: (state) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  shape: shape,
                  color: theme.backgroundColor,
                  child: ListTile(
                    shape: shape,
                    dense: true,
                    title: Text(
                      _arrangementTypes(item),
                      style: bodyStyle.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      state.errorText ?? _scheduleSummary(item),
                      style: bodyStyle.copyWith(
                        fontSize: 12,
                        color: state.hasError
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: theme.textColor,
                      size: 20,
                    ),
                    onTap: () => _editArrangement(pet, original: item),
                  ),
                ),
              ),
            ),
        ],
        _estimate(bodyStyle, available),
        if (pricing['mixFree'] == true || pricing['successOnly'] == true) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final label in [
                if (pricing['mixFree'] == true) '可拌食者免費',
                if (pricing['successOnly'] == true) '未成功不收費',
              ])
                Chip(
                  avatar: Icon(
                    Icons.check,
                    size: 16,
                    color: theme.primaryColor,
                  ),
                  label: Text(label, style: bodyStyle.copyWith(fontSize: 12)),
                  shape: shape,
                  side: BorderSide(color: theme.cardBorderColor),
                  backgroundColor: theme.primaryColor.withValues(alpha: .08),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
        ExpansionTile(
          key: const PageStorageKey<String>('medication-fee-details'),
          dense: true,
          tilePadding: EdgeInsets.zero,
          title: Text('查看計費說明', style: bodyStyle),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              medRule(pricing, includeFeeWaivers: false),
              style: bodyStyle.copyWith(fontSize: 12),
            ),
            if (pricing['successOnly'] == true)
              Text(
                medicationCollectsAdvance(pricing)
                    ? '未成功的用藥費於退房時扣除。'
                    : '未成功的用藥不計入退房應付金額。',
                style: bodyStyle.copyWith(fontSize: 12),
              ),
            if (['visit', 'day'].contains(pricing['mode']))
              Text(
                medicationPaymentDescription(pricing),
                style: bodyStyle.copyWith(fontSize: 12),
              ),
            if (note.isNotEmpty)
              Text(note, style: bodyStyle.copyWith(fontSize: 12)),
            Text('實際用藥安排由店家確認。', style: bodyStyle.copyWith(fontSize: 12)),
          ],
        ),
      ],
    );
  }
}
