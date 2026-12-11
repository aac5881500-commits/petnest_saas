part of 'medication_widgets.dart';

String _arrivalScheduleSummary(List<Map<String, dynamic>> items) {
  final pets = items.map((item) => item['petId']).whereType<String>().toSet();
  final slots = items
      .expand((item) => medList(item['dates']))
      .fold(0, (total, day) => total + (day['times'] as List).length);
  return slots == 0
      ? '${pets.length} 隻貓需要核對'
      : '${pets.length} 隻貓 · $slots 筆用藥時段';
}

Future<bool> checkMedicationOrderConfirmation(
  BuildContext context,
  Map<String, dynamic> booking, {
  VoidCallback? onViewOrderConfirmation,
}) async {
  if (BookingKind.isDaycare(booking) ||
      !const {
        'pending',
        'pending_confirmation',
        'pending_payment',
        'unpaid',
      }.contains(booking['status'])) {
    return true;
  }
  final action = BookingPaymentStatus.needsInitialPaymentConfirm(booking)
      ? BookingPaymentStatus.initialPaymentChoice(booking).confirmButtonLabel
      : '確認訂單';
  final go = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.assignment_turned_in_outlined),
      title: Text('請先$action'),
      content: const Text('完成訂單確認後，即可核對用藥日期與時段。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('關閉'),
        ),
        if (onViewOrderConfirmation != null)
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('前往$action'),
          ),
      ],
    ),
  );
  if (go == true && context.mounted) onViewOrderConfirmation?.call();
  return false;
}

Future<void> openMedicationArrangement(
  BuildContext context, {
  required String bookingId,
  required Map<String, dynamic> booking,
  Future<void> Function(Map<String, dynamic>)? submitProposal,
  VoidCallback? onViewOrderConfirmation,
}) async {
  if (!await checkMedicationOrderConfirmation(
        context,
        booking,
        onViewOrderConfirmation: onViewOrderConfirmation,
      ) ||
      !context.mounted) {
    return;
  }
  final atArrival = !BookingKind.isDaycare(booking);
  final m = medMap(booking['medication']), setting = medMap(m['setting']);
  var draft = medMap(m['request']);
  if (medList(draft['preferences']).isNotEmpty) {
    draft['requiredPetIds'] = medList(
      draft['preferences'],
    ).map((entry) => entry['petId']).toList();
  }
  final note = TextEditingController(),
      amount = TextEditingController(
        text: m['agreedAmount'] == null ? '' : '${m['agreedAmount']}',
      );
  bool outside = false;
  final form = GlobalKey<FormState>();
  final start = booking['startDate'] as Timestamp,
      end = booking['endDate'] as Timestamp;
  final preferences = medList(draft['preferences']);
  final pets = medList(booking['pets']);
  final estimate = medMap(m['estimate']);
  var editing = atArrival;
  var changed = false;
  var saving = false;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => StatefulBuilder(
        builder: (ctx, update) {
          final medicines = medList(draft['medicines']);
          final needsSchedule =
              medicines.isEmpty ||
              medicines.any((entry) => entry['schedule'] == 'custom') ||
              draft['careStart'] == null ||
              draft['careEnd'] == null;
          final estimatedAmount = changed ? null : estimate['amount'];
          return Scaffold(
            appBar: AppBar(
              title: Text(
                atArrival
                    ? '到店核對用藥'
                    : editing
                    ? '調整用藥安排'
                    : '用藥時程與費用',
              ),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: atArrival ? 1240 : 650),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    children: [
                      if (atArrival)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '核對用藥日期與時段',
                                style: Theme.of(ctx).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              const Text('勾選要排入的日期。藥名與用量可在記錄結果時補填。'),
                            ],
                          ),
                        ),
                      if (editing)
                        Form(
                          key: form,
                          child: MedicationRequestEditor(
                            shopId: '${booking['shopId']}',
                            pets: pets,
                            setting: setting,
                            startDate: start.toDate(),
                            endDate: end.toDate(),
                            initial: {...draft, 'preferences': preferences},
                            allowPhotoUpload: false,
                            showFeeWaiverNotices: true,
                            reviewByDate: atArrival,
                            onChanged: (value) => update(() {
                              draft = value;
                              changed = true;
                            }),
                          ),
                        ),
                      if (!editing || atArrival) ...[
                        if (!editing) ...[
                          _MedicationWaiverNotices(setting),
                          if (needsSchedule)
                            const Text('以下是預約需求。填寫藥品與執行時間後，即可送飼主確認。'),
                          for (final pet in pets)
                            if ([
                              ...medicines,
                              ...preferences,
                            ].any((entry) => entry['petId'] == medPetId(pet)))
                              medCard('${pet['name'] ?? '貓咪'}', [
                                for (final entry in medicines.where(
                                  (entry) => entry['petId'] == medPetId(pet),
                                ))
                                  Text(
                                    '${entry['name']}｜每次 ${entry['dose']}\n'
                                    '${scheduleText(entry)}',
                                  ),
                                for (final entry in preferences.where(
                                  (entry) => entry['petId'] == medPetId(pet),
                                ))
                                  Text(_medicationRequestLine(entry, '客人希望')),
                              ]),
                          medCard('店家負責的用藥期間', [
                            Text(
                              draft['careStart'] != null &&
                                      draft['careEnd'] != null
                                  ? '${medDate(draft['careStart'])} ～ ${medDate(draft['careEnd'])}'
                                  : '待確認交接時間',
                            ),
                          ]),
                          OutlinedButton.icon(
                            onPressed: () => update(() => editing = true),
                            icon: const Icon(Icons.edit_outlined),
                            label: Text(
                              needsSchedule ? '填寫藥品與執行時間' : '修改藥品與執行時間',
                            ),
                          ),
                          medCard('用藥費用', [
                            Text(
                              estimatedAmount is num
                                  ? '原安排預估 NT\$ $estimatedAmount'
                                  : '依送出的安排計價',
                            ),
                            if (m['advanceAmount'] case final num advance
                                when advance > 0)
                              Text('已列入預約應付 NT\$ $advance，退房合併核算。'),
                          ]),
                        ],
                        ExpansionTile(
                          title: Text(
                            estimate['manual'] == true
                                ? '用藥報價與說明'
                                : '特殊時段、報價或給飼主的說明',
                          ),
                          subtitle: const Text('需要告知飼主、另行報價或配合特殊時段時使用。'),
                          initiallyExpanded:
                              changed ||
                              estimate['manual'] == true ||
                              amount.text.isNotEmpty ||
                              note.text.isNotEmpty ||
                              outside,
                          childrenPadding: const EdgeInsets.all(12),
                          children: [
                            medInput(note, '安排／調整說明', lines: 3),
                            medInput(amount, '整筆用藥報價（元）', number: true),
                            const Text('一般安排按店家規則計價。系統要求另行報價時，請填寫整筆用藥費。'),
                            CheckboxListTile(
                              title: const Text('已確認可配合超出照護時段的需求'),
                              value: outside,
                              onChanged: (value) =>
                                  update(() => outside = value ?? false),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: Material(
              color: Theme.of(ctx).colorScheme.surface,
              elevation: 3,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    heightFactor: 1,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 7,
                      children: [
                        if (atArrival)
                          Text(
                            _arrivalScheduleSummary(
                              changed || medicines.isNotEmpty
                                  ? medicines
                                  : preferences,
                            ),
                            style: Theme.of(ctx).textTheme.labelLarge,
                          ),
                        SizedBox(
                          width: 400,
                          child: FilledButton(
                            onPressed: saving
                                ? null
                                : editing
                                ? () async {
                                    if (form.currentState?.validate() == true) {
                                      if (atArrival) {
                                        form.currentState!.save();
                                        final selected = medList(
                                          draft['medicines'],
                                        );
                                        if (selected.isEmpty ||
                                            selected.any(
                                              (entry) =>
                                                  entry['schedule'] == 'custom',
                                            )) {
                                          medError(ctx, '請至少填好一項藥品和執行時間。');
                                          return;
                                        }
                                        update(() => saving = true);
                                        try {
                                          await medCall(
                                            'manageBookingMedication',
                                            {
                                              'bookingId': bookingId,
                                              'action': 'confirmAtArrival',
                                              'revision': m['revision'],
                                              'request': draft,
                                              'note': note.text.trim(),
                                              'allowOutside': outside,
                                              'agreedAmount': ?int.tryParse(
                                                amount.text,
                                              ),
                                            },
                                          );
                                          if (ctx.mounted) {
                                            Navigator.pop(ctx, true);
                                          }
                                        } catch (e) {
                                          if (ctx.mounted) {
                                            update(() => saving = false);
                                            medError(ctx, e);
                                          }
                                        }
                                      } else {
                                        update(() => editing = false);
                                      }
                                    }
                                  }
                                : needsSchedule
                                ? null
                                : () => Navigator.pop(ctx, true),
                            child: Text(
                              atArrival
                                  ? '確認並加入用藥排程'
                                  : editing
                                  ? '套用並查看摘要'
                                  : '送出安排給飼主確認',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
  final text = note.text.trim(), quoted = int.tryParse(amount.text);
  note.dispose();
  amount.dispose();
  if (ok == true && context.mounted) {
    if (atArrival) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已加入用藥排程')));
      return;
    }
    await submitProposal?.call({
      'revision': m['revision'],
      'request': draft,
      'note': text,
      'allowOutside': outside,
      'agreedAmount': ?quoted,
    });
  }
}
