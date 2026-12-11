part of 'medication_widgets.dart';

class MedicationTodayPage extends StatelessWidget {
  const MedicationTodayPage({super.key, required this.shopId});
  final String shopId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('今日用藥待辦')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('shopId', isEqualTo: shopId)
          .where('status', isEqualTo: 'checked_in')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('無法讀取照護待辦，請確認訂單權限後重試。'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs
            .where(
              (d) =>
                  d.data()['status'] == 'checked_in' &&
                  medMap(d.data()['medication'])['state'] == 'confirmed' &&
                  medMap(d.data()['medication'])['finalized'] != true,
            )
            .toList();
        if (docs.isEmpty) return const Center(child: Text('目前沒有入住中的已確認用藥需求'));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('展開各訂單的「今日」待辦記錄結果。'),
            for (final doc in docs)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${doc.data()['customerName'] ?? ''}｜${doc.data()['roomName'] ?? '未分房'}',
                  ),
                  BookingMedicationPanel(
                    bookingId: doc.id,
                    booking: doc.data(),
                    staff: true,
                    initialFilter: 'today',
                  ),
                ],
              ),
          ],
        );
      },
    ),
  );
}

class _MedicationResultForm extends StatefulWidget {
  const _MedicationResultForm({
    required this.bookingId,
    required this.booking,
    required this.task,
    required this.entry,
    this.onRecorded,
    this.onSaved,
    this.recordTask,
  });

  final String bookingId;
  final Map<String, dynamic> booking, task;
  final BookingMedicationTask? entry;
  final VoidCallback? onRecorded;
  final ValueChanged<Map<String, dynamic>>? onSaved;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? recordTask;

  @override
  State<_MedicationResultForm> createState() => _MedicationResultFormState();
}

class _MedicationResultFormState extends State<_MedicationResultForm> {
  late final _medication = medMap(widget.booking['medication']);
  late final task = widget.task;
  BookingMedicationTask? get entry => widget.entry;
  late String? result = task['result'] == 'pending'
      ? null
      : task['result'] as String? ?? (entry == null ? 'done' : null);
  String? validation;
  late final medicines = medList(medMap(_medication['request'])['medicines'])
      .where(
        (medicine) => (task['medicineIds'] as List).contains(medicine['id']),
      )
      .toList();
  late final results = <String, String>{
    for (final medicine in medicines)
      '${medicine['id']}':
          '${medMap(task['medicineResults'])[medicine['id']] ?? (entry == null ? 'done' : '')}',
  };
  final medicineDetails = <String, Map<String, String>>{};
  late final note = TextEditingController(text: '${task['note'] ?? ''}');
  late final scheduled = DateTime.parse('${task['scheduledAt']}');
  late DateTime actual =
      DateTime.tryParse('${task['actualAt'] ?? ''}') ??
      initialCareActualTime(scheduled, DateTime.now());
  Uint8List? _carePhotoBytes;
  Map<String, dynamic>? _savedResultResponse;
  bool saving = false;
  bool lateCheckInBackfill = false;
  DateTime? _recordDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse('$value');
  }

  bool get _allSkipped => medicines.length == 1
      ? result == 'skipped'
      : results.values.every((v) => v == 'skipped');
  bool get _beforeCheckIn {
    if (medicines.length == 1
        ? result == 'skipped'
        : results.values.every((v) => v == 'skipped')) {
      return false;
    }
    final checkIn = _recordDate(widget.booking['checkInAt']);
    return checkIn != null &&
        actual.millisecondsSinceEpoch ~/ 60000 <
            checkIn.millisecondsSinceEpoch ~/ 60000;
  }

  DateTime get _opensAt => scheduled.subtract(const Duration(hours: 1));

  bool get _tooEarly =>
      _opensAt.isAfter(DateTime.now()) &&
      activeBookingTimeTest(widget.booking, widget.bookingId) == null;

  late final CareOpeningClock _openingClock;
  void _refreshOpening() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _openingClock = CareOpeningClock(opensAt: _opensAt)
      ..addListener(_refreshOpening);
  }

  @override
  void dispose() {
    _openingClock.dispose();
    note.dispose();
    super.dispose();
  }

  Widget resultChoices(
    String? selected,
    ValueChanged<String>? onSelected, {
    required bool canMix,
  }) {
    const options = [
      ('done', '成功', Icons.check_circle_outline_rounded, Color(0xFF237546)),
      ('failed', '未成功', Icons.error_outline_rounded, Color(0xFFB34A43)),
      ('skipped', '未執行', Icons.pause_circle_outline_rounded, Color(0xFF6D7180)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var index = 0; index < options.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final (value, label, icon, color) = options[index];
                    final active = selected == value;
                    return Semantics(
                      selected: active,
                      button: true,
                      child: Material(
                        color: active ? color : color.withValues(alpha: .05),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: active
                                ? color
                                : color.withValues(alpha: .25),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onSelected == null
                              ? null
                              : () => onSelected(value),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 14,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  icon,
                                  size: 25,
                                  color: active ? Colors.white : color,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: active ? Colors.white : color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
        if (canMix) ...[
          const SizedBox(height: 8),
          ChoiceChip(
            label: Text(medicationResults['mixed']!),
            selected: selected == 'mixed',
            onSelected: onSelected == null ? null : (_) => onSelected('mixed'),
          ),
        ],
      ],
    );
  }

  Future<void> _editMedicine(Map<String, dynamic> medicine) async {
    final id = '${medicine['id']}';
    final current = {
      ..._recordedMedicine(task, medicine),
      ...?medicineDetails[id],
    };
    final values = <String, String>{
      for (final field in ['name', 'dose', 'instruction'])
        field: '${current[field] ?? ''}',
    };
    final updated = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.medication_outlined),
            SizedBox(width: 10),
            Text('藥品補充'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '補齊入住前未提供的資料；會隨執行結果一起儲存。',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              for (final (field, label, limit) in const [
                ('name', '藥名', 100),
                ('dose', '每次用量', 100),
                ('instruction', '使用方式與注意事項', 1000),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    initialValue: values[field],
                    maxLength: limit,
                    maxLines: field == 'instruction' ? 3 : 1,
                    decoration: InputDecoration(
                      labelText: label,
                      border: const OutlineInputBorder(),
                      filled: true,
                    ),
                    onChanged: (value) => values[field] = value,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(values),
            child: const Text('套用補充'),
          ),
        ],
      ),
    );
    if (updated != null && mounted) {
      setState(() => medicineDetails[id] = updated);
    }
  }

  Future<void> _save() async {
    if (saving || _tooEarly) return;
    FocusScope.of(context).unfocus();
    final values = medicines.length > 1 ? results.values : [result ?? ''];
    if (medicines.isEmpty || values.any((value) => value.isEmpty)) {
      setState(() => validation = '請確認每項用藥的執行結果');
      return;
    }
    final recordTime = _allSkipped ? DateTime.now() : actual;
    final start = _recordDate(
      widget.booking['startDate'] ??
          medMap(_medication['request'])['careStart'],
    );
    if (activeBookingTimeTest(widget.booking, widget.bookingId) == null &&
        recordTime.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      setState(() => validation = '實際時間不可晚於現在，請修改時間');
      return;
    }
    if (!values.every((value) => value == 'skipped') &&
        start != null &&
        actual.millisecondsSinceEpoch ~/ 60000 <
            start.millisecondsSinceEpoch ~/ 60000) {
      setState(() => validation = '實際時間早於預約入住日期，請核對日期與時間');
      return;
    }
    if (_beforeCheckIn && !lateCheckInBackfill) {
      setState(() => validation = '此時間早於系統辦理入住時間；若為晚辦入住補登，請勾選確認');
      return;
    }
    setState(() {
      saving = true;
      validation = null;
    });
    final onRecorded = widget.onRecorded;
    try {
      final response =
          _savedResultResponse ??
          await (widget.recordTask ??
              (payload) => medCall('manageBookingMedication', payload))({
            'bookingId': widget.bookingId,
            'action': 'record',
            'revision': _medication['revision'],
            'taskId': task['id'],
            if (task['result'] != null && task['result'] != 'pending')
              'correctResult': true,
            'result':
                result ??
                (values.every((value) => value == 'done') ? 'done' : 'partial'),
            if (medicines.length > 1) 'medicineResults': results,
            if (medicineDetails.isNotEmpty) 'medicineDetails': medicineDetails,
            'actualAt': recordTime.toUtc().toIso8601String(),
            if (_beforeCheckIn) 'lateCheckInBackfill': lateCheckInBackfill,
            'note': note.text.trim(),
          });
      if (!mounted) return;
      if (response['ok'] != true) throw StateError('尚未確認儲存成功，請重新讀取紀錄確認');
      _savedResultResponse = response;
      if (_carePhotoBytes case final bytes?) {
        await uploadCareTaskPhoto(
          bookingId: widget.bookingId,
          taskId: '${task['id']}',
          kind: 'medication',
          bytes: bytes,
        );
      }
      var saved = medMap(response['medication']);
      if (saved.isEmpty && widget.onSaved != null) {
        final fresh = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.bookingId)
            .get(const GetOptions(source: Source.server));
        if (!mounted) return;
        final booking = fresh.data();
        if (booking == null || booking['shopId'] != widget.booking['shopId']) {
          throw StateError('無法確認儲存結果，請重新讀取紀錄');
        }
        saved = medMap(booking['medication']);
        final recorded = medList(
          saved['tasks'],
        ).where((t) => t['id'] == task['id']).firstOrNull;
        if (recorded == null || recorded['result'] == 'pending') {
          throw StateError('伺服器尚未確認這筆補登，請重新讀取紀錄');
        }
      }
      if (saved.isNotEmpty) widget.onSaved?.call(saved);
      // Release the saving pop guard before closing; never close on failure.
      setState(() {
        saving = false;
        validation = null;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (onRecorded == null) {
        Navigator.of(context).pop();
      } else {
        onRecorded();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          saving = false;
          validation = _savedResultResponse != null
              ? '結果已儲存，照片上傳失敗，可再試一次。'
              : medicationErrorMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext ctx) {
    final roomName = '${widget.booking['roomName'] ?? ''}'.trim();
    final entry = this.entry;
    void update(VoidCallback change) => setState(() {
      change();
      validation = null;
    });
    return PopScope(
      canPop: !saving,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: IgnorePointer(
              ignoring: saving,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(20),
                children: [
                  BookingTimeTestBanner(
                    booking: widget.booking,
                    bookingId: widget.bookingId,
                  ),
                  CareOpeningNotice(opensAt: _opensAt, locked: _tooEarly),
                  Text('記錄執行結果', style: Theme.of(ctx).textTheme.titleLarge),
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('請確認原訂日期與實際結果。儲存成功後會自動關閉，已完成項目會從待補清單移除。'),
                  ),
                  const SizedBox(height: 12),
                  Card.outlined(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entry != null) ...[
                            Row(
                              children: [
                                const CircleAvatar(
                                  radius: 18,
                                  child: Icon(Icons.pets, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    entry.pet,
                                    style: Theme.of(ctx).textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 16,
                              runSpacing: 6,
                              children: [
                                Text(
                                  '房間：${roomName.isEmpty ? '尚未分房' : roomName}',
                                ),
                                if ('${widget.booking['customerName'] ?? ''}'
                                    .trim()
                                    .isNotEmpty)
                                  Text("飼主：${widget.booking['customerName']}"),
                                Text(entry.types),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            '原訂 ${medDate(task['scheduledAt'])}',
                            style: TextStyle(
                              color: Theme.of(ctx).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (medicines.length > 1) const Text('請分別選擇每種藥品的結果。'),
                  for (final medicine in medicines) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _medicineTitle({
                          ..._recordedMedicine(task, medicine),
                          ...?medicineDetails['${medicine['id']}'],
                        }),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${medicineDetails['${medicine['id']}']?['instruction'] ?? _recordedMedicine(task, medicine)['instruction'] ?? ''}',
                      ),
                      trailing: TextButton.icon(
                        onPressed: _tooEarly
                            ? null
                            : () => _editMedicine(medicine),
                        icon: Icon(
                          medicineDetails.containsKey('${medicine['id']}')
                              ? Icons.check_circle_outline
                              : Icons.add_circle_outline,
                          size: 16,
                        ),
                        label: Text(
                          medicineDetails.containsKey('${medicine['id']}')
                              ? '已補充'
                              : '藥品補充',
                        ),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const Text(
                      '執行結果',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    resultChoices(
                      medicines.length == 1 ? result : results[medicine['id']],
                      _tooEarly
                          ? null
                          : (value) => update(() {
                              if (medicines.length == 1) {
                                result = value;
                              } else {
                                results['${medicine['id']}'] = value;
                              }
                            }),
                      canMix: medicine['mix'] == true,
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (_allSkipped)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('未執行只記錄本次確認時間，保留原訂時段，不代表實際餵藥。'),
                    )
                  else
                    CareActualTimeField(
                      scheduledAt: scheduled,
                      value: actual,
                      enabled: !_tooEarly && !saving,
                      onChanged: (value) => update(() => actual = value),
                    ),
                  if (_beforeCheckIn)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: lateCheckInBackfill,
                      onChanged: saving || _tooEarly
                          ? null
                          : (value) => update(
                              () => lateCheckInBackfill = value == true,
                            ),
                      title: const Text('確認為晚辦入住的歷史補登'),
                      subtitle: Text(
                        '系統辦理入住：${medDate(widget.booking['checkInAt'])}。若確實在此之前已入住並執行，請勾選確認；說明可不填。否則請修正實際時間。',
                      ),
                    ),
                  if (entry != null)
                    CareTaskPhotoField(
                      bytes: _carePhotoBytes,
                      enabled: !saving && !_tooEarly,
                      hasPhoto:
                          medMap(
                            widget.booking['careTaskPhotos'],
                          )['medication:${task['id']}'] !=
                          null,
                      onChanged: (bytes) =>
                          update(() => _carePhotoBytes = bytes),
                    ),
                  TextField(
                    controller: note,
                    enabled: !saving,
                    maxLines: 3,
                    onChanged: (_) {
                      if (validation != null) update(() => validation = null);
                    },
                    decoration: const InputDecoration(
                      labelText: '說明（選填）',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          if (saving) const LinearProgressIndicator(),
          if (saving || validation != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                saving
                    ? '正在儲存，請稍候…完成後會自動關閉'
                    : _savedResultResponse != null
                    ? validation!
                    : '尚未儲存成功：$validation',
                style: TextStyle(
                  color: saving
                      ? Theme.of(ctx).colorScheme.primary
                      : Theme.of(ctx).colorScheme.error,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: saving || _tooEarly ? null : _save,
                child: Text(
                  saving
                      ? '儲存中…'
                      : _savedResultResponse != null
                      ? '完成照片上傳'
                      : '儲存結果',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
