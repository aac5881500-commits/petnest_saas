part of 'medication_widgets.dart';

class BookingMedicationPanel extends StatefulWidget {
  const BookingMedicationPanel({
    super.key,
    required this.bookingId,
    required this.booking,
    this.staff = false,
    this.canManage = true,
    this.initialFilter = 'all',
    this.taskId,
    this.summaryOnly = false,
    this.customerDetails = false,
    this.arrangementLayout = false,
    this.inlineTaskResult = false,
    this.tabbedDetails = false,
    this.onTaskRecorded,
    this.onTaskRecordSaved,
    this.recordTask,
    this.onViewOrderConfirmation,
    this.referencePricing = const {},
  });
  final String bookingId;
  final Map<String, dynamic> booking;
  final bool staff;
  final bool canManage;
  final bool summaryOnly;
  final bool customerDetails;
  final bool arrangementLayout;
  final bool inlineTaskResult;
  final bool tabbedDetails;
  final VoidCallback? onTaskRecorded;
  final ValueChanged<Map<String, dynamic>>? onTaskRecordSaved;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? recordTask;
  final VoidCallback? onViewOrderConfirmation;
  final Map<String, dynamic> referencePricing;
  final String initialFilter;
  final String? taskId;
  @override
  State<BookingMedicationPanel> createState() => _BookingMedicationPanelState();
}

class _BookingMedicationPanelState extends State<BookingMedicationPanel> {
  bool busy = false;
  bool _openedTaskForm = false;
  @override
  void initState() {
    super.initState();
  }

  Map<String, dynamic> get medication => medMap(widget.booking['medication']);
  Future<void> act(
    String action, [
    Map<String, dynamic> extra = const {},
  ]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await medCall('manageBookingMedication', {
        'bookingId': widget.bookingId,
        'revision': medication['revision'],
        'action': action,
        ...extra,
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('用藥資料已更新')));
      }
    } catch (e) {
      if (mounted) medError(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = medication;
    final request = medMap(
      m.isEmpty ? widget.booking['medicationRequest'] : m['request'],
    );
    final setting = medMap(m['setting']);
    final preferences = medList(request['preferences']);
    final medicines = medList(request['medicines']),
        tasks = medList(m['tasks']);
    final pets = medList(widget.booking['pets']);
    String petName(Object? id) => pets
        .where((p) => medPetId(p) == id)
        .map((p) => '${p['name']}')
        .join('、');
    if (widget.taskId != null) {
      final task = tasks
          .where((entry) => entry['id'] == widget.taskId)
          .firstOrNull;
      final entry = BookingMedicationTask.fromBooking(
        widget.booking,
      ).where((entry) => entry.id == widget.taskId).firstOrNull;
      if (task == null || entry == null) {
        return const Text('這個用藥時段已取消或變更');
      }
      final canRecord =
          widget.staff &&
          widget.canManage &&
          BookingMedicationTask.canRecord(widget.booking);
      final ids = task['medicineIds'];
      if (canRecord && widget.inlineTaskResult) {
        return _MedicationResultForm(
          bookingId: widget.bookingId,
          booking: widget.booking,
          task: task,
          entry: entry,
          onRecorded: widget.onTaskRecorded,
          onSaved: widget.onTaskRecordSaved,
          recordTask: widget.recordTask,
        );
      }
      if (canRecord && !_openedTaskForm) {
        _openedTaskForm = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            record(task, entry: entry);
          }
        });
      }
      return MedicationRecordCard(
        entry: entry,
        room: '${widget.booking['roomName'] ?? '尚未分房'}',
        owner: '${widget.booking['customerName'] ?? ''}',
        scheduled: medDate(task['scheduledAt']),
        actual: entry.actualAt == null
            ? ''
            : medDate(entry.actualAt!.toIso8601String()),
        note: '${task['note'] ?? ''}',
        medicines: [
          for (final medicine in medicines)
            if (ids is List && ids.contains(medicine['id']))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_medicineTitle(_recordedMedicine(task, medicine))),
                subtitle: Text(
                  [
                    '${_recordedMedicine(task, medicine)['instruction'] ?? ''}',
                    if (medicationResults[medMap(
                          task['medicineResults'],
                        )[medicine['id']]]
                        case final String result)
                      result,
                  ].where((text) => text.isNotEmpty).join(' · '),
                ),
              ),
        ],
        action: canRecord
            ? FilledButton(
                onPressed: busy ? null : () => record(task, entry: entry),
                child: const Text('記錄執行結果'),
              )
            : null,
      );
    }
    final estimate = medMap(m['estimate']);
    final customerLayout = widget.customerDetails && !widget.staff;
    final status = isCancelledMedicationBooking(widget.booking)
        ? '訂單已取消・用藥安排已停止'
        : m['finalized'] == true
        ? '用藥費已結算'
        : medicationStates[m['state']] ?? '待店家確認';
    final theme = BookingDetailUi.of(context);

    Widget requestEntry(Map<String, dynamic> entry) {
      final name = petName(entry['petId']);
      return customerLayout || widget.staff || widget.arrangementLayout
          ? _CustomerMedicationRequest(entry: entry, petName: name)
          : Text(_medicationRequestLine(entry, name));
    }

    Widget panel(List<Widget> children, {bool showStatus = true}) {
      if (widget.arrangementLayout) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: children,
          ),
        );
      }
      if (widget.staff) {
        return Card.outlined(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text('用藥協助', style: Theme.of(context).textTheme.titleMedium),
                ...children,
              ],
            ),
          ),
        );
      }
      if (!customerLayout) return medCard('用藥協助', children);
      final accent = m['state'] == 'confirmed' || m['finalized'] == true
          ? theme.success
          : theme.primary;
      return BookingDetailCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const BookingDetailSectionTitle('用藥協助'),
            if (showStatus)
              Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ...children,
          ],
        ),
      );
    }

    Widget fee(String text, {List<String> details = const []}) {
      if (widget.arrangementLayout) {
        final colors = Theme.of(context).colorScheme;
        return ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          tileColor: colors.primaryContainer.withValues(alpha: 0.45),
          leading: Icon(Icons.receipt_long_outlined, color: colors.primary),
          title: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      }
      if (!customerLayout) return Text(text);
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: theme.primary.withValues(alpha: 0.08),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.receipt_long_outlined, size: 18, color: theme.muted),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: theme.text,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  for (final detail in details)
                    Text(
                      detail,
                      style: TextStyle(color: theme.text, height: 1.45),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget customerFee() {
      final finalized = m['finalized'] == true;
      final declined = ['declined', 'cancelled'].contains(m['state']);
      final bookingStatus = widget.booking['status'];
      final closed =
          ['completed', 'cancelled', 'checked_out'].contains(bookingStatus) ||
          widget.booking['settlementConfirmed'] == true ||
          widget.booking['settledAt'] != null;
      final advance = m['advanceAmount'];
      final finalAmount = m['finalAmount'];
      final agreed = m['agreedAmount'];
      final estimateAmount = estimate['amount'];
      if (finalized) {
        return fee(finalAmount is num ? '用藥結算 NT\$ $finalAmount' : '用藥費已結算');
      }
      if (declined || bookingStatus == 'cancelled') return fee('用藥安排未成立');
      final reference = setting.isEmpty
          ? widget.referencePricing
          : const <String, dynamic>{};
      final price = setting.isEmpty ? reference : setting;
      final unit = _medPriceUnit(price['mode']);
      final defaultPrice = price['price'];
      final String? rate = switch (price['mode']) {
        'free' => '免費',
        'quote' => '評估後報價',
        _ when unit.isNotEmpty && defaultPrice is num && defaultPrice >= 0 =>
          '每隻貓每$unit NT\$ $defaultPrice',
        _ => null,
      };
      // Old requests may have schedules but no rate or estimate snapshot.
      // Show a reference estimate only, never use it as an amount due.
      final referenceQuote =
          !closed &&
              agreed is! num &&
              estimateAmount is! num &&
              estimate['manual'] != true &&
              rate != null &&
              reference.isNotEmpty
          ? _medicationPreferenceQuote(
              reference,
              preferences,
              _bookingMedicationStayDays(widget.booking),
            )
          : null;
      return fee(
        agreed is num
            ? '店家報價 NT\$ $agreed'
            : estimateAmount is num
            ? '用藥預估 NT\$ $estimateAmount'
            : referenceQuote != null
            ? '依現行費率預估 NT\$ ${referenceQuote.amount}'
            : '本單用藥費待確認',
        details: [
          if (rate != null && setting.isNotEmpty) '下單時的店家預設費率：$rate',
          if (rate != null && reference['enabled'] == true) ...[
            '店家目前參考費率：$rate',
            if (referenceQuote != null && unit.isNotEmpty)
              'NT\$ $defaultPrice × ${referenceQuote.units} $unit',
            '這筆訂單未保存下單時的費率，請以店家確認的金額為準。',
          ],
          if (advance is num && advance > 0)
            closed
                ? '預估用藥費 NT\$ $advance 曾列入預約應付，請向店家核對用藥結算紀錄。'
                : '預估用藥費 NT\$ $advance 已列入預約應付，退房依實際結果調整。'
          else if (closed)
            '請向店家核對本單的用藥結算紀錄。'
          else if (setting['mode'] == 'free')
            '依本單費率免費。'
          else if (m.isEmpty || setting.isEmpty)
            '本單尚無用藥收款紀錄，費用由店家確認，退房時結算。'
          else
            '用藥費尚未收款，退房時依實際用藥結果結算。',
        ],
      );
    }

    if (m.isEmpty && preferences.isEmpty && medicines.isEmpty) {
      return customerLayout
          ? panel([const Text('這筆訂單沒有用藥協助紀錄。')], showStatus: false)
          : const SizedBox.shrink();
    }
    if (m.isEmpty || widget.summaryOnly) {
      return panel([
        if (!customerLayout)
          Text(status, style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final entry in [...preferences, ...medicines]) requestEntry(entry),
        if (m.isEmpty &&
            !widget.summaryOnly &&
            widget.staff &&
            widget.canManage &&
            !['cancelled', 'completed'].contains(widget.booking['status']) &&
            widget.booking['settlementConfirmed'] != true &&
            widget.booking['settlementLocked'] != true &&
            widget.booking['settledAt'] == null)
          if (request['expectedAdvanceAmount'] case final num advance
              when advance > 0)
            const Text('這筆舊訂單有預收金額待核對。請先確認帳務，避免重複收費。')
          else
            FilledButton(
              onPressed: busy ? null : () => act('prepareLegacy'),
              child: const Text('開始核對用藥申請'),
            ),
        if (customerLayout && m.isEmpty)
          Text(
            '藥品與劑量由店家確認後顯示。',
            style: TextStyle(color: theme.muted, height: 1.5),
          ),
        if (!customerLayout &&
            m['finalized'] != true &&
            (m['advanceAmount'] as num? ?? 0) > 0)
          Text('預估用藥費已列入預約應付，退房依實際結果調整。', style: TextStyle(color: theme.muted)),
        if (customerLayout)
          customerFee()
        else if (m['finalized'] == true && m['finalAmount'] is num)
          fee("用藥結算 NT\$ ${m['finalAmount']}")
        else if (m['agreedAmount'] is num)
          fee("店家報價 NT\$ ${m['agreedAmount']}")
        else if (estimate['amount'] is num)
          fee("用藥預估 NT\$ ${estimate['amount']}")
        else if (!['declined', 'cancelled'].contains(m['state']))
          fee('用藥費待店家確認'),
      ]);
    }
    final locked =
        (widget.staff && !widget.canManage) ||
        widget.booking['settlementConfirmed'] == true ||
        widget.booking['settlementLocked'] == true ||
        widget.booking['settledAt'] != null ||
        ['completed', 'cancelled'].contains(widget.booking['status']) ||
        m['finalized'] == true;
    final confirmed = m['state'] == 'confirmed';
    if (widget.staff && (confirmed || m['finalized'] == true)) {
      if (widget.tabbedDetails && locked) {
        return MedicationArrangementTabs(
          medication: m,
          earlyCheckout:
              widget.booking['earlyCheckoutPreparedAt'] != null ||
              tasks.any((task) => task['earlyCheckout'] == true),
          records: MedicationExecutionOverview(
            tasks: tasks,
            petName: petName,
            initialFilter: widget.initialFilter,
            medicineLabel: (task) => medicines
                .where((x) => (task['medicineIds'] as List).contains(x['id']))
                .map(
                  (x) =>
                      '${_medicineTitle(_recordedMedicine(task, x))}${medMap(task['medicineResults'])[x['id']] == null ? '' : '（${medicationResults[medMap(task['medicineResults'])[x['id']]] ?? '待確認'}）'}',
                )
                .join('、'),
          ),
          arrangement: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(medRule(setting)),
              if (m['proposalNote'] != null) Text('店家說明：${m['proposalNote']}'),
              for (final entry in [...preferences, ...medicines])
                requestEntry(entry),
              ExpansionTile(
                title: const Text('用藥操作紀錄'),
                children: medList(m['history']).reversed
                    .map(
                      (h) => ListTile(
                        dense: true,
                        title: Text(
                          '${medDate(h['at'])}・${h['byName'] ?? '店家人員'}',
                        ),
                        subtitle: Text('${h['note'] ?? h['action'] ?? ''}'),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          fees: MedicationFeeSummary(
            medication: m,
            booking: widget.booking,
            loadPreview: () => medCall('manageBookingMedication', {
              'bookingId': widget.bookingId,
              'revision': m['revision'],
              'action': 'previewFinal',
            }),
          ),
        );
      }

      final execution = Card.outlined(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .56,
            ),
            child: SingleChildScrollView(
              child: MedicationExecutionOverview(
                tasks: tasks,
                petName: petName,
                initialFilter: widget.initialFilter,
                medicineLabel: (task) => medicines
                    .where(
                      (x) => (task['medicineIds'] as List).contains(x['id']),
                    )
                    .map(
                      (x) =>
                          '${_medicineTitle(_recordedMedicine(task, x))}${medMap(task['medicineResults'])[x['id']] == null ? '' : '（${medicationResults[medMap(task['medicineResults'])[x['id']]] ?? '待確認'}）'}',
                    )
                    .join('、'),
                onRecord:
                    !locked && widget.booking['status'] == 'checked_in' && !busy
                    ? (task) => record(task)
                    : null,
              ),
            ),
          ),
        ),
      );
      final feeAndDetails = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          MedicationFeeSummary(
            key: ValueKey(
              'med-fee-${m['revision']}-${m['finalized']}-${tasks.map((t) => '${t['result']}-${t['finished']}').join(',')}',
            ),
            medication: m,
            booking: widget.booking,
            loadPreview: () => medCall('manageBookingMedication', {
              'bookingId': widget.bookingId,
              'revision': m['revision'],
              'action': 'previewFinal',
            }),
          ),
          const SizedBox(height: 12),
          if (!locked)
            FilledButton(
              onPressed:
                  busy ||
                      tasks.any(
                        (t) =>
                            t['finished'] != true &&
                            [
                              'pending',
                              'partial',
                              'mixed',
                            ].contains(t['result']),
                      )
                  ? null
                  : finalize,
              child: const Text('確認用藥費並帶入退房結算'),
            ),
          const SizedBox(height: 8),
          Card.outlined(
            margin: EdgeInsets.zero,
            child: ExpansionTile(
              title: const Text('收費規則與完整安排'),
              subtitle: const Text('查看藥品、日期與原預估金額'),
              childrenPadding: const EdgeInsets.all(12),
              children: [
                Text(medRule(setting)),
                if (m['proposalNote'] != null)
                  Text('店家說明：${m['proposalNote']}'),
                for (final entry in [...preferences, ...medicines])
                  requestEntry(entry),
                if (!locked &&
                    tasks.every((t) => t['result'] == 'pending')) ...[
                  OutlinedButton(
                    onPressed: busy ? null : propose,
                    child: const Text('修改用藥排程'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => explain('cancel', '取消協助原因（請先與客人確認）'),
                    child: const Text('取消整份用藥協助'),
                  ),
                ],
              ],
            ),
          ),
          Card.outlined(
            margin: const EdgeInsets.only(top: 8),
            child: ExpansionTile(
              key: PageStorageKey(('medication-history', widget.bookingId)),
              title: const Text('用藥操作紀錄'),
              children: medList(m['history']).reversed
                  .map(
                    (h) => ListTile(
                      dense: true,
                      title: Text(
                        '${medDate(h['at'])}・${h['byName'] ?? '店家人員'}',
                      ),
                      subtitle: Text('${h['note'] ?? h['action'] ?? ''}'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      );
      return LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 720
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: execution),
                  const SizedBox(width: 14),
                  Expanded(flex: 5, child: feeAndDetails),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  feeAndDetails,
                  const SizedBox(height: 12),
                  execution,
                ],
              ),
      );
    }
    return panel([
      if (!customerLayout && (confirmed || m['finalized'] == true)) ...[
        const Divider(),
        MedicationExecutionOverview(
          tasks: tasks,
          petName: petName,
          initialFilter: widget.initialFilter,
          medicineLabel: (task) => medicines
              .where((x) => (task['medicineIds'] as List).contains(x['id']))
              .map(
                (x) =>
                    '${_medicineTitle(_recordedMedicine(task, x))}${medMap(task['medicineResults'])[x['id']] == null ? '' : '（${medicationResults[medMap(task['medicineResults'])[x['id']]] ?? '待確認'}）'}',
              )
              .join('、'),
          onRecord:
              !locked &&
                  widget.staff &&
                  widget.booking['status'] == 'checked_in' &&
                  !busy
              ? (task) => record(task)
              : null,
        ),
        if (!locked && widget.staff) ...[
          FilledButton(
            onPressed: busy ? null : finalize,
            child: const Text('確認用藥費並帶入退房結算'),
          ),
          if (tasks.every((t) => t['result'] == 'pending'))
            TextButton(
              onPressed: busy
                  ? null
                  : () => explain('cancel', '取消協助原因（請先與客人確認）'),
              child: const Text('取消整份用藥協助'),
            ),
        ],
      ],
      const SizedBox(height: 8),
      if (!customerLayout)
        Text(
          m['finalized'] == true
              ? '用藥費已結算'
              : medicationStates[m['state']] ?? '待確認',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      if (widget.staff &&
          (setting['mixFree'] == true || setting['successOnly'] == true)) ...[
        const SizedBox(height: 8),
        _MedicationWaiverNotices(setting),
      ],
      if (widget.staff && !confirmed && !locked) ...[
        const SizedBox(height: 8),
        Text(
          m['state'] == 'pending_customer'
              ? '已送出安排，等待飼主同意。飼主確認後，入住中的用藥時段就會顯示「填寫結果」。'
              : _atArrival
              ? '飼主到店後，核對時間與用量即可加入排程。'
              : '核對用藥需求後，送出時程與費用給飼主確認。',
        ),
        const SizedBox(height: 12),
      ],
      if (!locked &&
          widget.staff &&
          (!confirmed || tasks.every((t) => t['result'] == 'pending')))
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy ? null : propose,
              child: Text(
                _atArrival
                    ? (confirmed ? '修改用藥排程' : '到店核對用藥')
                    : confirmed
                    ? '調整用藥安排（須重新確認）'
                    : m['state'] == 'pending_customer'
                    ? '修改安排並重新送確認'
                    : '準備用藥時程與費用',
              ),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => explain('decline', '無法提供原因'),
              child: const Text('無法提供'),
            ),
          ],
        ),
      Text(medRule(setting, includeFeeWaivers: !widget.staff)),
      if (!customerLayout && (m['advanceAmount'] as num? ?? 0) > 0)
        Text("預估用藥費 NT\$ ${m['advanceAmount']} 已列入預約應付，退房依實際結果調整。")
      else if (!customerLayout &&
          ['visit', 'day', 'night'].contains(setting['mode']))
        const Text('用藥費於退房依實際結果結算。'),
      if (widget.customerDetails &&
          preferences.isNotEmpty &&
          request['careStart'] != null &&
          request['careEnd'] != null)
        Text(
          "預計照護期間：${medDate(request['careStart'])}～${medDate(request['careEnd'])}",
        ),
      if (preferences.isNotEmpty) ...[
        if (!customerLayout || !confirmed)
          for (final entry in preferences) requestEntry(entry),
        if (customerLayout)
          customerFee()
        else if (estimate['amount'] != null)
          fee('用藥預估 NT\$ ${estimate['amount']}')
        else
          fee('費用待店家報價'),
        if (medicines.isEmpty) const Text('藥品與照護細節待到店交接，店家確認後才安排執行。'),
      ] else ...[
        Text(
          '旅館負責期間：${medDate(request['careStart'])}～${medDate(request['careEnd'])}',
        ),
        if (customerLayout) ...[
          Text('預計 ${estimate['plannedCount'] ?? tasks.length} 次'),
          customerFee(),
        ] else
          Text(
            '預計 ${estimate['plannedCount'] ?? tasks.length} 次｜${m['agreedAmount'] != null
                ? '已提報總價 ${m['agreedAmount']} 元'
                : estimate['amount'] == null
                ? '待報價'
                : '預估 ${estimate['amount']} 元'}',
          ),
      ],
      if (!customerLayout && m['finalized'] == true)
        Text('結算 ${m['finalAmount']} 元，已帶入訂單額外費用。'),
      if ('${m['proposalNote'] ?? ''}'.isNotEmpty)
        Text('店家說明：${m['proposalNote']}'),
      if (!confirmed &&
          !locked &&
          m['state'] == 'pending_shop' &&
          !widget.staff)
        const Text('到店時請與店家核對日期、時間和用量。'),
      if (medicines.isNotEmpty)
        ExpansionTile(
          key: PageStorageKey(('medication-instructions', widget.bookingId)),
          title: const Text('藥品與使用指示'),
          initiallyExpanded: false,
          children: medicines
              .map(
                (x) => ListTile(
                  title: Text(
                    '${petName(x['petId'])}｜${x['name']}（${medicationTypes[x['type']]}）',
                  ),
                  subtitle: Text(
                    '每次 ${x['dose']}\n${scheduleText(x)}\n${x['instruction']}\n${x['reason'] ?? ''}${x['mix'] == true ? '\n可拌食' : ''}'
                    '${widget.customerDetails && x['from'] != null && x['until'] != null ? '\n適用期間：${medDate(x['from'])}～${medDate(x['until'])}' : ''}',
                  ),
                  trailing: '${x['photoPath'] ?? ''}'.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '藥袋照片',
                          onPressed: () =>
                              showMedicationPhoto(context, '${x['photoPath']}'),
                          icon: const Icon(Icons.image_outlined),
                        ),
                ),
              )
              .toList(),
        ),
      if (!locked && !widget.staff && m['state'] == 'pending_customer')
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      final revision = m['revision'];
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('確認用藥安排與收費'),
                          scrollable: true,
                          content: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(medRule(setting)),
                              const SizedBox(height: 8),
                              if (m['agreedAmount'] case final num quote)
                                Text('您同意的報價上限為 NT\$ $quote。')
                              else if (estimate['amount']
                                  case final num projected)
                                Text('目前預估 NT\$ $projected，退房依約定規則及實際執行紀錄確認。')
                              else
                                const Text('退房依約定規則及實際執行紀錄確認用藥費。'),
                              if (m['advanceAmount'] case final num advance
                                  when advance > 0)
                                Text('NT\$ $advance 已列入預約應付，退房合併核算差額。'),
                              const SizedBox(height: 8),
                              const Text(
                                '請先核對寵物、藥品、用量、時段與旅館負責期間。若需調整，請返回提出修改。',
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('返回檢查'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('同意安排'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && mounted) {
                        await act('accept', {'revision': revision});
                      }
                    },
              child: const Text('同意安排與費用'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => explain('reject', '需要調整的地方'),
              child: const Text('請店家調整'),
            ),
          ],
        ),
      ExpansionTile(
        key: PageStorageKey(('medication-history', widget.bookingId)),
        title: const Text('用藥操作紀錄'),
        subtitle: const Text('查看送出、飼主確認與安排變更'),
        children: medList(m['history']).reversed
            .map(
              (h) => ListTile(
                dense: true,
                title: Text(
                  '${medDate(h['at'])}｜${{'confirmAtArrival': '店家完成到店核對', 'propose': '店家提出安排', 'accept': '客人同意', 'reject': '客人要求調整', 'decline': '店家無法提供', 'cancel': '取消協助', 'record': '記錄執行', 'finalize': '費用結算'}[h['action']] ?? h['action']}',
                ),
                subtitle: Text(
                  '${h['note'] ?? ''}${h['amount'] == null ? '' : '｜${h['amount']} 元'}\n操作人：${h['byName'] ?? '訂單相關人員'}',
                ),
              ),
            )
            .toList(),
      ),
      if (busy) const LinearProgressIndicator(),
    ]);
  }

  Future<void> explain(String action, String title) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: const InputDecoration(labelText: '請填寫原因'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('返回'),
          ),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('確認'),
          ),
        ],
      ),
    );
    final note = c.text.trim();
    c.dispose();
    if (ok == true) await act(action, {'note': note});
  }

  bool get _atArrival => widget.booking['serviceType'] != 'daycare';

  Future<void> propose() => openMedicationArrangement(
    context,
    bookingId: widget.bookingId,
    booking: widget.booking,
    submitProposal: (request) => act('propose', request),
    onViewOrderConfirmation: widget.onViewOrderConfirmation,
  );

  Future<void> record(
    Map<String, dynamic> task, {
    BookingMedicationTask? entry,
  }) => showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
        child: _MedicationResultForm(
          bookingId: widget.bookingId,
          booking: widget.booking,
          task: task,
          entry: entry,
        ),
      ),
    ),
  );

  Future<void> finalize() async {
    if (busy) return;
    setState(() => busy = true);
    Map<String, dynamic> preview;
    try {
      preview = await medCall('manageBookingMedication', {
        'bookingId': widget.bookingId,
        'revision': medication['revision'],
        'action': 'previewFinal',
      });
    } catch (e) {
      if (mounted) {
        medError(context, e);
        setState(() => busy = false);
      }
      return;
    }
    if (!mounted) return;
    setState(() => busy = false);
    final amount = TextEditingController(
          text: '${medication['agreedAmount'] ?? ''}',
        ),
        note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('確認用藥費'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                preview['amount'] == null
                    ? '已同意總報價 ${preview['agreedAmount']} 元，請確認最終金額。'
                    : '依已確認規則：${preview['units']} 個計費單位，共 ${preview['amount']} 元。',
              ),
              if (preview['billingDays'] is List)
                ExpansionTile(
                  title: const Text('查看計費日期明細'),
                  children: [
                    for (final day
                        in (preview['billingDays'] as List).whereType<Map>())
                      ListTile(
                        dense: true,
                        title: Text('${day['date']}'),
                        trailing: Text('${day['count']} 個計費單位'),
                      ),
                  ],
                ),
              const Text('確認後會鎖定用藥紀錄，最終費用帶入退房結算。請再核對整筆應收或退款。'),
              if (medication['advanceAmount'] case final num advance
                  when advance > 0)
                Text('預約應付原含 NT\$ $advance 用藥費，退房只核算差額。'),
              if (medication['agreedAmount'] != null)
                medInput(amount, '最終金額（不得超過已同意報價）', number: true),
              medInput(note, '結算說明（特殊報價必填）', lines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('返回'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('確認帶入'),
          ),
        ],
      ),
    );
    final value = int.tryParse(amount.text), text = note.text.trim();
    amount.dispose();
    note.dispose();
    if (ok == true) {
      await act('finalize', {
        'finalAmount': value,
        'note': text,
        'revision': preview['revision'],
      });
    }
  }
}
