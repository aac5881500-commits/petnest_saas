part of 'medication_widgets.dart';

class MedicationRequestEditor extends StatefulWidget {
  const MedicationRequestEditor({
    super.key,
    required this.shopId,
    required this.pets,
    required this.setting,
    required this.startDate,
    required this.endDate,
    required this.onChanged,
    this.initial,
    this.allowPhotoUpload = true,
    this.showFeeWaiverNotices = false,
    this.reviewByDate = false,
  });
  final String shopId;
  final List<Map<String, dynamic>> pets;
  final Map<String, dynamic> setting;
  final DateTime startDate, endDate;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final Map<String, dynamic>? initial;
  final bool allowPhotoUpload;
  final bool showFeeWaiverNotices;
  final bool reviewByDate;
  @override
  State<MedicationRequestEditor> createState() =>
      _MedicationRequestEditorState();
}

class _MedicationRequestEditorState extends State<MedicationRequestEditor> {
  late DateTime start, end;
  late List<Map<String, dynamic>> medicines;
  late Set<String> requiredPets;
  DateTime local(Object? raw, DateTime fallback) {
    final v = DateTime.tryParse('$raw');
    return v == null
        ? fallback
        : DateTime.parse(
            DateFormat(
              "yyyy-MM-dd'T'HH:mm:ss",
            ).format(v.toUtc().add(const Duration(hours: 8))),
          );
  }

  @override
  void initState() {
    super.initState();
    start = local(
      widget.initial?['careStart'],
      DateTime(
        widget.startDate.year,
        widget.startDate.month,
        widget.startDate.day,
        15,
      ),
    );
    end = local(
      widget.initial?['careEnd'],
      DateTime(
        widget.endDate.year,
        widget.endDate.month,
        widget.endDate.day,
        12,
      ),
    );
    final petIds = widget.pets.map(medPetId).toSet();
    medicines = medList(
      widget.initial?['medicines'],
    ).where((medicine) => petIds.contains(medicine['petId'])).toList();
    if (widget.reviewByDate && medicines.isEmpty) {
      for (final entry in medList(widget.initial?['preferences'])) {
        final dates = medList(entry['dates']);
        final types = entry['types'];
        if (dates.isEmpty ||
            types is! List ||
            types.isEmpty ||
            !petIds.contains(entry['petId'])) {
          continue;
        }
        medicines.add({
          'petId': entry['petId'],
          'type': types.first,
          'name': entry['name'] ?? '',
          'dose': entry['dose'] ?? '',
          'instruction': entry['note'] ?? '',
          'schedule': 'dated',
          'dates': dates,
        });
      }
    }
    requiredPets = {
      ...medicines.map((medicine) => '${medicine['petId']}'),
      ...?(widget.initial?['requiredPetIds'] as List?)?.whereType<String>(),
    }.intersection(petIds);
  }

  List<Map<String, dynamic>> get selectedMedicines => [
    for (final medicine in medicines)
      if (medicine['schedule'] != 'dated')
        medicine
      else if (_selectedDays(medicine).isNotEmpty)
        {...medicine, 'dates': _selectedDays(medicine)},
  ];

  List<Map<String, dynamic>> _selectedDays(Map<String, dynamic> medicine) =>
      medList(medicine['dates'])
          .where(
            (day) =>
                day['included'] != false && (day['times'] as List).isNotEmpty,
          )
          .map((day) => {'date': day['date'], 'times': day['times']})
          .toList();

  void emit() => widget.onChanged({
    'careStart': medIso(start),
    'careEnd': medIso(end),
    'medicines': selectedMedicines,
    'requiredPetIds': requiredPets.toList(),
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.reviewByDate)
        FormField<bool>(
          onSaved: (_) => emit(),
          builder: (_) => const SizedBox.shrink(),
        ),
      if (!widget.reviewByDate && widget.showFeeWaiverNotices)
        _MedicationWaiverNotices(widget.setting),
      if (!widget.reviewByDate) ...[
        Text(
          medRule(
            widget.setting,
            includeFeeWaivers: !widget.showFeeWaiverNotices,
          ),
        ),
        Text(
          '照護時段：${medList(widget.setting['windows']).map((w) => '${w['start']}～${w['end']}').join('、')}',
        ),
        if ('${widget.setting['note'] ?? ''}'.isNotEmpty)
          Text('${widget.setting['note']}'),
        const SizedBox(height: 8),
        const Text('依與飼主核對的日期、時間和藥袋指示填寫。'),
      ],
      if (widget.reviewByDate)
        LayoutBuilder(
          builder: (context, constraints) {
            const gutter = 20.0;
            final width = constraints.maxWidth >= 880 && widget.pets.length > 1
                ? (constraints.maxWidth - gutter) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: gutter,
              runSpacing: gutter,
              children: [
                for (final pet in widget.pets)
                  SizedBox(width: width, child: _petSection(pet)),
              ],
            );
          },
        )
      else
        for (final pet in widget.pets) _petSection(pet),
      if (!widget.reviewByDate && requiredPets.isNotEmpty) ...[
        const Divider(),
        const Text('店家負責的用藥期間'),
        const Text('填寫店家開始與停止負責用藥的時間。飼主已在家完成的次數請從安排中移除。'),
        TextButton(
          onPressed: () => pickRange(true),
          child: Text('開始：${DateFormat('MM/dd HH:mm').format(start)}'),
        ),
        TextButton(
          onPressed: () => pickRange(false),
          child: Text('結束：${DateFormat('MM/dd HH:mm').format(end)}'),
        ),
        FormField<bool>(
          validator: (_) => end.isAfter(start) ? null : '交接結束須晚於開始時間',
          builder: (state) => state.hasError
              ? Text(
                  state.errorText!,
                  style: TextStyle(
                    color: Theme.of(state.context).colorScheme.error,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    ],
  );
  Widget _petSection(Map<String, dynamic> pet) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: widget.reviewByDate
              ? CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.pets, size: 19),
                )
              : null,
          title: Text(
            widget.reviewByDate
                ? '${pet['name'] ?? '貓咪'}'
                : '${pet['name'] ?? '貓咪'}需要用藥協助',
            style: widget.reviewByDate
                ? theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  )
                : null,
          ),
          subtitle: widget.reviewByDate ? const Text('用藥協助') : null,
          value: requiredPets.contains(medPetId(pet)),
          onChanged: (v) {
            setState(() {
              if (v) {
                requiredPets.add(medPetId(pet));
              } else {
                requiredPets.remove(medPetId(pet));
                medicines.removeWhere((m) => m['petId'] == medPetId(pet));
              }
            });
            emit();
          },
        ),
        if (requiredPets.contains(medPetId(pet))) ...[
          for (final entry in medList(widget.initial?['preferences']))
            if (entry['petId'] == medPetId(pet) &&
                (!widget.reviewByDate || medList(entry['dates']).isEmpty)) ...[
              Text(_medicationRequestLine(entry, '飼主預約需求')),
              for (final suggested in _requestedSchedules(entry))
                TextButton.icon(
                  onPressed: medicines.length >= 20
                      ? null
                      : () => edit(pet, null, suggested: suggested),
                  icon: const Icon(Icons.add),
                  label: Text('帶入 ${suggested['label']}'),
                ),
            ],
          FormField<bool>(
            validator: (_) {
              final selected = selectedMedicines.where(
                (m) => m['petId'] == medPetId(pet),
              );
              if (selected.isEmpty) {
                return widget.reviewByDate
                    ? '請排入至少一個用藥時段，或關閉此需求。'
                    : '請新增至少一筆藥品，或關閉此需求';
              }
              return null;
            },
            builder: (state) => state.hasError
                ? Text(
                    state.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          for (final m in medicines.where((m) => m['petId'] == medPetId(pet)))
            if (widget.reviewByDate && m['schedule'] == 'dated')
              _datedCard(pet, m)
            else
              Card(
                child: ListTile(
                  title: Text('${m['name']}｜${medicationTypes[m['type']]}'),
                  subtitle: Text(
                    '每次 ${m['dose']}\n${scheduleText(m)}${m['from'] == null ? '' : '\n${medDate(m['from'])}～${medDate(m['until'])}'}',
                  ),
                  isThreeLine: false,
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: '編輯',
                        onPressed: () => edit(pet, m),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: '刪除',
                        onPressed: () {
                          setState(() => medicines.remove(m));
                          emit();
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: medicines.length >= 20 ? null : () => edit(pet, null),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('新增藥品／保健品'),
            ),
          ),
        ],
      ],
    );
    if (!widget.reviewByDate) return content;
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: content,
      ),
    );
  }

  Widget _datedCard(Map<String, dynamic> pet, Map<String, dynamic> medicine) {
    final days = medList(medicine['dates']);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = '${medicine['name'] ?? ''}'.trim();
    final dose = '${medicine['dose'] ?? ''}'.trim();
    return Card.outlined(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: colors.surfaceContainerLow,
            child: ListTile(
              leading: Icon(Icons.medication_outlined, color: colors.primary),
              title: Text(
                medicationTypes[medicine['type']] ?? '用藥',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                [
                  if (name.isNotEmpty) name,
                  if (dose.isNotEmpty) '每次 $dose',
                ].join(' · '),
              ),
              trailing: TextButton(
                onPressed: () => edit(pet, medicine),
                child: const Text('藥名與用量'),
              ),
            ),
          ),
          for (final (index, day) in days.indexed) ...[
            if (index > 0) const Divider(height: 1),
            _datedRow(medicine, days, day, index),
          ],
        ],
      ),
    );
  }

  Widget _datedRow(
    Map<String, dynamic> medicine,
    List<Map<String, dynamic>> days,
    Map<String, dynamic> day,
    int index,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final included = day['included'] != false;
    final times = (day['times'] as List).whereType<String>().toList();
    final date = CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: included,
      dense: true,
      title: Text(
        DateFormat('yyyy/MM/dd').format(DateTime.parse('${day['date']}')),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: included ? null : const Text('不排入'),
      onChanged: (value) => setState(() {
        day['included'] = value;
        medicine['dates'] = days;
        emit();
      }),
    );
    final slots = !included
        ? Text(
            times.join('、'),
            style: TextStyle(color: colors.onSurfaceVariant),
          )
        : Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final time in times)
                InputChip(
                  backgroundColor: colors.secondaryContainer.withValues(
                    alpha: .48,
                  ),
                  avatar: Icon(Icons.schedule, size: 16, color: colors.primary),
                  label: Text(
                    time,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => _changeTime(medicine, days, day, time),
                  onDeleted: () => setState(() {
                    day['times'] = times
                        .where((value) => value != time)
                        .toList();
                    medicine['dates'] = days;
                    emit();
                  }),
                  deleteButtonTooltipMessage: '刪除 $time',
                ),
              if (times.length < 12)
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('加時間'),
                  onPressed: () => _changeTime(medicine, days, day),
                ),
            ],
          );
    return ColoredBox(
      color: index.isEven ? colors.surface : colors.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 410
              ? Row(
                  children: [
                    SizedBox(width: 140, child: date),
                    const SizedBox(width: 12),
                    Expanded(child: slots),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    date,
                    Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 6),
                      child: slots,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _changeTime(
    Map<String, dynamic> medicine,
    List<Map<String, dynamic>> days,
    Map<String, dynamic> day, [
    String? old,
  ]) async {
    final parts = (old ?? '09:00').split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts.first),
        minute: int.parse(parts.last),
      ),
    );
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final times = (day['times'] as List).whereType<String>().toList();
    if (value == old) return;
    if (times.contains(value)) {
      medError(context, '這天已有相同用藥時間。');
      return;
    }
    setState(() {
      times.remove(old);
      times.add(value);
      day['times'] = times..sort();
      medicine['dates'] = days;
      emit();
    });
  }

  Future<void> pickRange(bool first) async {
    final value = await medPickDateTime(
      context,
      first ? start : end,
      widget.startDate,
      DateTime(
        widget.endDate.year,
        widget.endDate.month,
        widget.endDate.day,
        23,
        59,
      ),
    );
    if (value != null) {
      setState(() {
        if (first) {
          start = value;
        } else {
          end = value;
        }
      });
      emit();
    }
  }

  Iterable<Map<String, dynamic>> _requestedSchedules(
    Map<String, dynamic> entry,
  ) sync* {
    final types = entry['types'];
    if (types is! List || types.isEmpty) return;
    final days = medList(entry['dates']);
    int index = 0;
    while (index < days.length) {
      final day = days[index++];
      final date = DateTime.tryParse('${day['date']}');
      final times = (day['times'] as List? ?? []).whereType<String>().toList();
      if (date == null || times.isEmpty) continue;
      var last = date;
      while (index < days.length) {
        final next = DateTime.tryParse('${days[index]['date']}');
        if (next == null ||
            next.difference(last).inDays != 1 ||
            (days[index]['times'] as List? ?? []).join(',') !=
                times.join(',')) {
          break;
        }
        last = next;
        index++;
      }
      final endOfDay = DateTime(last.year, last.month, last.day, 23, 59);
      final format = DateFormat('MM/dd');
      final dateLabel = date == last
          ? format.format(date)
          : '${format.format(date)}–${format.format(last)}';
      yield {
        'type': types.first,
        'times': times,
        'name': entry['name'],
        'dose': entry['dose'],
        'instruction': entry['note'],
        'from': medIso(date.isBefore(start) ? start : date),
        'until': medIso(endOfDay.isAfter(end) ? end : endOfDay),
        'label': '$dateLabel ${times.join('、')}',
      };
    }
  }

  Future<void> edit(
    Map<String, dynamic> pet,
    Map<String, dynamic>? old, {
    Map<String, dynamic>? suggested,
  }) async {
    final value = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MedicationMedicineDialog(
        shopId: widget.shopId,
        setting: widget.setting,
        petId: medPetId(pet),
        initial: old ?? suggested,
        start: start,
        end: end,
        allowPhotoUpload: widget.allowPhotoUpload,
        allowMissingDetails: widget.reviewByDate,
      ),
    );
    if (value != null && mounted) {
      setState(() {
        final i = old == null ? -1 : medicines.indexOf(old);
        if (i < 0) {
          medicines.add(value);
        } else {
          medicines[i] = value;
        }
      });
      emit();
    }
  }
}
