part of 'medication_widgets.dart';

String scheduleText(Map<String, dynamic> m) => m['schedule'] == 'dated'
    ? medList(m['dates'])
          .map((day) => '${day['date']} ${(day['times'] as List).join('、')}')
          .join('\n')
    : m['schedule'] == 'interval'
    ? '從使用期間起點每隔 ${m['intervalHours']} 小時'
    : m['schedule'] == 'custom'
    ? '其他安排：${m['custom']}'
    : '${m['schedule'] == 'meal' ? '隨餐（時間待確認）' : '每日'} ${(m['times'] as List? ?? []).join('、')}';

class MedicationMedicineDialog extends StatefulWidget {
  const MedicationMedicineDialog({
    super.key,
    required this.shopId,
    required this.setting,
    required this.petId,
    required this.start,
    required this.end,
    this.initial,
    this.allowPhotoUpload = true,
    this.allowMissingDetails = false,
  });
  final String shopId, petId;
  final Map<String, dynamic> setting;
  final Map<String, dynamic>? initial;
  final DateTime start, end;
  final bool allowPhotoUpload;
  final bool allowMissingDetails;
  @override
  State<MedicationMedicineDialog> createState() =>
      _MedicationMedicineDialogState();
}

class _MedicationMedicineDialogState extends State<MedicationMedicineDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      dose = TextEditingController(),
      instruction = TextEditingController(),
      reason = TextEditingController(),
      hours = TextEditingController(),
      custom = TextEditingController(),
      pills = TextEditingController();
  late String type, schedule, photoPath;
  late bool mix;
  bool uploading = false, limited = false;
  late DateTime from, until;
  List<String> times = [];
  @override
  void initState() {
    super.initState();
    final m = widget.initial ?? {};
    name.text = '${m['name'] ?? ''}';
    dose.text = '${m['dose'] ?? ''}';
    instruction.text = '${m['instruction'] ?? ''}';
    reason.text = '${m['reason'] ?? ''}';
    hours.text = '${m['intervalHours'] ?? ''}';
    custom.text = '${m['custom'] ?? ''}';
    pills.text = '${m['pills'] ?? 0}';
    final accepted = (widget.setting['types'] as List? ?? []).where(
      (v) => medicationTypes.containsKey(v),
    );
    type = '${m['type'] ?? (accepted.isEmpty ? 'oral' : accepted.first)}';
    schedule = '${m['schedule'] ?? 'fixed'}';
    mix = m['mix'] == true;
    photoPath = '${m['photoPath'] ?? ''}';
    times = (m['times'] as List? ?? []).map((v) => '$v').toList();
    limited = m['from'] != null;
    from = parseLocal(m['from'], widget.start);
    until = parseLocal(m['until'], widget.end);
  }

  DateTime parseLocal(Object? v, DateTime fallback) {
    final d = DateTime.tryParse('$v');
    return d == null
        ? fallback
        : DateTime.parse(
            DateFormat(
              "yyyy-MM-dd'T'HH:mm:ss",
            ).format(d.toUtc().add(const Duration(hours: 8))),
          );
  }

  @override
  void dispose() {
    for (final c in [name, dose, instruction, reason, hours, custom, pills]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initial == null ? '新增藥品／保健品' : '編輯用藥'),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('依藥袋或獸醫指示填寫；不同藥品請分開新增。'),
              medInput(
                name,
                widget.allowMissingDetails ? '藥名（選填）' : '名稱',
                required: !widget.allowMissingDetails,
              ),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: '服務類型'),
                items: (widget.setting['types'] as List? ?? [])
                    .where((v) => medicationTypes.containsKey(v))
                    .map(
                      (v) => DropdownMenuItem(
                        value: '$v',
                        child: Text(medicationTypes[v]!),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => type = v!),
              ),
              medInput(
                dose,
                widget.allowMissingDetails
                    ? '每次用量與單位（選填）'
                    : '每次用量與單位，例如 1 顆、0.5 ml',
                required: !widget.allowMissingDetails,
              ),
              if (type == 'oral')
                medInput(pills, '每次藥錠／膠囊顆數（非錠劑填 0）', number: true),
              medInput(
                instruction,
                widget.allowMissingDetails ? '使用方式與注意事項（選填）' : '使用方式與注意事項',
                required: !widget.allowMissingDetails,
                lines: 3,
              ),
              medInput(reason, '用藥原因（選填）'),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('依原有指示可拌入食物'),
                value: mix,
                onChanged: (v) => setState(() => mix = v!),
              ),
              if (schedule != 'dated') ...[
                DropdownButtonFormField<String>(
                  initialValue: schedule,
                  decoration: const InputDecoration(labelText: '用藥安排'),
                  items: const [
                    DropdownMenuItem(value: 'fixed', child: Text('每日指定時間')),
                    DropdownMenuItem(value: 'meal', child: Text('隨餐（填預計餐時）')),
                    DropdownMenuItem(value: 'interval', child: Text('每隔幾小時')),
                    DropdownMenuItem(
                      value: 'custom',
                      child: Text('其他安排，請店家確認'),
                    ),
                  ],
                  onChanged: (v) => setState(() => schedule = v!),
                ),
                if (['fixed', 'meal'].contains(schedule)) ...[
                  Wrap(
                    spacing: 6,
                    children: times
                        .map(
                          (t) => InputChip(
                            label: Text(t),
                            onDeleted: () => setState(() => times.remove(t)),
                          ),
                        )
                        .toList(),
                  ),
                  TextButton(
                    onPressed: times.length >= 12
                        ? null
                        : () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (t != null && mounted) {
                              final value =
                                  '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                              setState(() {
                                if (!times.contains(value)) {
                                  times.add(value);
                                  times.sort();
                                }
                              });
                            }
                          },
                    child: const Text('＋新增時間'),
                  ),
                  Text('這項藥品每天安排 ${times.length} 個時間；預約試算會依旅館實際負責的期間計算。'),
                ],
                if (schedule == 'interval') ...[
                  medInput(hours, '間隔小時（1～168）', required: true, number: true),
                  const Text('以此藥使用期間的開始時間作為第一筆，請確認與原有指示一致。'),
                ],
                if (schedule == 'custom')
                  medInput(custom, '請說明安排，店家須確認具體時間', required: true, lines: 3),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('只在指定期間使用'),
                  value: limited,
                  onChanged: (v) => setState(() => limited = v!),
                ),
                if (limited) ...[
                  TextButton(
                    onPressed: () => pick(true),
                    child: Text('開始：${DateFormat('MM/dd HH:mm').format(from)}'),
                  ),
                  TextButton(
                    onPressed: () => pick(false),
                    child: Text(
                      '結束：${DateFormat('MM/dd HH:mm').format(until)}',
                    ),
                  ),
                ],
              ],
              if (photoPath.isNotEmpty) ...[
                const Text('已附藥袋照片'),
                TextButton(
                  onPressed: () => showMedicationPhoto(context, photoPath),
                  child: const Text('查看照片'),
                ),
              ],
              if (widget.allowPhotoUpload)
                OutlinedButton.icon(
                  onPressed: uploading ? null : upload,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    uploading
                        ? '照片上傳中…'
                        : photoPath.isEmpty
                        ? '上傳藥袋／說明照片'
                        : '更換照片',
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: uploading ? null : () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: uploading ? null : save,
        child: const Text('儲存藥品'),
      ),
    ],
  );
  Future<void> pick(bool first) async {
    final v = await medPickDateTime(
      context,
      first ? from : until,
      widget.start,
      widget.end,
    );
    if (v != null && mounted) {
      setState(() {
        if (first) {
          from = v;
        } else {
          until = v;
        }
      });
    }
  }

  void save() {
    if (!form.currentState!.validate()) return;
    if (['fixed', 'meal'].contains(schedule) && times.isEmpty) {
      medError(context, '請新增至少一個時間');
      return;
    }
    if (schedule == 'interval' &&
        ((int.tryParse(hours.text) ?? 0) < 1 ||
            (int.tryParse(hours.text) ?? 0) > 168)) {
      medError(context, '間隔請填 1～168 的整數');
      return;
    }
    if (limited &&
        (until.isBefore(from) ||
            from.isBefore(widget.start) ||
            until.isAfter(widget.end))) {
      medError(context, '使用期間須在交接期間內');
      return;
    }
    final count = int.tryParse(pills.text);
    if (type == 'oral' && (count == null || count < 0 || count > 100)) {
      medError(context, '顆數請填 0～100 的整數');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'petId': widget.petId,
      'name': name.text.trim(),
      'type': type,
      'dose': dose.text.trim(),
      'instruction': instruction.text.trim(),
      'reason': reason.text.trim(),
      'mix': mix,
      'pills': type == 'oral' ? count : 0,
      'schedule': schedule,
      'times': times,
      if (schedule == 'dated') 'dates': widget.initial?['dates'],
      'intervalHours': int.tryParse(hours.text) ?? 0,
      'custom': custom.text.trim(),
      'photoPath': photoPath,
      if (limited) 'from': medIso(from),
      if (limited) 'until': medIso(until),
    });
  }

  Future<void> upload() async {
    setState(() => uploading = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) throw Exception('請選擇 10 MB 以下的照片');
      final decoded = imaging.decodeImage(bytes);
      if (decoded == null) throw Exception('無法讀取照片，請選擇 JPG 或 PNG');
      final jpeg = imaging.encodeJpg(
        imaging.copyResize(
          decoded,
          width: decoded.width > 1600 ? 1600 : decoded.width,
        ),
        quality: 80,
      );
      if (jpeg.length > 5 * 1024 * 1024) throw Exception('照片過大，請縮小後重試');
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('請先登入');
      final path =
          'medication_uploads/$uid/${widget.shopId}/${DateTime.now().microsecondsSinceEpoch}.jpg';
      await FirebaseStorage.instance
          .ref(path)
          .putData(jpeg, SettableMetadata(contentType: 'image/jpeg'));
      if (mounted) setState(() => photoPath = path);
    } catch (e) {
      if (mounted) medError(context, e);
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }
}
