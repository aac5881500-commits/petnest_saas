part of 'medication_widgets.dart';

class MedicationSettingsPage extends StatefulWidget {
  const MedicationSettingsPage({
    super.key,
    required this.shopId,
    this.embedded = false,
    this.loadSetting,
    this.saveSetting,
  });
  final String shopId;
  final bool embedded;
  final Future<Map<String, dynamic>> Function()? loadSetting;
  final Future<void> Function(Map<String, dynamic>)? saveSetting;
  @override
  MedicationSettingsPageState createState() => MedicationSettingsPageState();
}

class MedicationSettingsPageState extends State<MedicationSettingsPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final form = GlobalKey<FormState>();
  final price = TextEditingController(),
      note = TextEditingController(),
      times = TextEditingController(),
      pills = TextEditingController();
  Map<String, dynamic> setting = {};
  Set<String> types = {};
  List<Map<String, dynamic>> windows = [];
  bool loading = true, saving = false, dirty = false;
  Object? error;
  bool _confirmingLeave = false;
  bool get hasUnsavedChanges => dirty;
  bool get isSaving => saving;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final raw = widget.loadSetting != null
          ? await widget.loadSetting!()
          : medMap(
              (await FirebaseFirestore.instance
                      .collection('shops')
                      .doc(widget.shopId)
                      .get())
                  .data()?['medicationSetting'],
            );
      if (!mounted) return;
      setting = {
        'enabled': false,
        'mode': 'quote',
        'price': 0,
        'mixFree': false,
        'successOnly': false,
        'splitTypes': false,
        'allowMultipleTypesPerArrangement': true,
        'dayRule': 'service_dates',
        'paymentTiming': 'checkout',
        ...raw,
      };
      types = (setting['types'] as List? ?? []).map((e) => '$e').toSet();
      windows = medList(setting['windows']);
      if (windows.isEmpty) {
        windows = [
          {'start': '09:00', 'end': '21:00'},
        ];
      }
      if (setting['mode'] == 'night') setting['mode'] = 'day';
      setting['dayRule'] = 'service_dates';
      price.text = '${setting['price'] ?? 0}';
      note.text = '${setting['note'] ?? ''}';
      times.text = '${setting['includedTimes'] ?? 0}';
      pills.text = '${setting['includedPills'] ?? 0}';
    } catch (e) {
      error = e;
    }
    if (mounted) setState(() => loading = false);
  }

  void change(VoidCallback fn) => setState(() {
    fn();
    dirty = true;
  });
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final amount = ['free', 'quote'].contains(setting['mode'])
        ? 0
        : int.tryParse(price.text);
    if (amount == null || amount < 0 || amount > 100000) {
      medError(context, '請輸入 0～100000 的整數金額');
      return;
    }
    if (setting['enabled'] == true && types.isEmpty) {
      medError(context, '請至少選擇一項可提供的服務');
      return;
    }
    for (final window in windows) {
      if ('${window['start']}'.compareTo('${window['end']}') >= 0) {
        medError(context, '照護結束時間須晚於開始時間');
        return;
      }
    }
    if ((int.tryParse(times.text) ?? -1) < 0 ||
        (int.tryParse(times.text) ?? 25) > 24 ||
        (int.tryParse(pills.text) ?? -1) < 0 ||
        (int.tryParse(pills.text) ?? 101) > 100) {
      medError(context, '每日次數請填 0～24，包含顆數請填 0～100 的整數');
      return;
    }
    setState(() => saving = true);
    try {
      final next = {
        ...setting,
        'types': types.toList(),
        'price': amount,
        'note': note.text.trim(),
        'windows': windows,
        'includedTimes': int.tryParse(times.text) ?? -1,
        'includedPills': int.tryParse(pills.text) ?? -1,
      };
      if (widget.saveSetting != null) {
        await widget.saveSetting!(next);
      } else {
        await medCall('saveMedicationSetting', {
          'shopId': widget.shopId,
          'setting': next,
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        setState(() => dirty = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('用藥協助設定已儲存')));
      }
    } catch (e) {
      if (mounted) medError(context, e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in [price, note, times, pills]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scaffold = Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('用藥協助設定')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: TextButton(onPressed: load, child: const Text('讀取失敗，重試')),
            )
          : _settingsForm(),
      bottomNavigationBar: loading || error != null ? null : _saveFooter(),
    );
    // The enclosing add-on route checks both drafts and owns the back prompt.
    if (widget.embedded) return scaffold;
    return PopScope(
      canPop: !dirty && !saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !dirty || saving || _confirmingLeave) return;
        final route = ModalRoute.of(context);
        _confirmingLeave = true;
        try {
          final leave = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('設定尚未儲存'),
              content: const Text('要放棄這次變更並離開嗎？'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('繼續編輯'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('放棄變更'),
                ),
              ],
            ),
          );
          if (leave == true && context.mounted && route?.isCurrent == true) {
            Navigator.of(context).pop(result);
          }
        } finally {
          _confirmingLeave = false;
        }
      },
      child: scaffold,
    );
  }

  Widget _settingsForm() => AbsorbPointer(
    absorbing: saving,
    child: Form(
      key: form,
      onChanged: () => setState(() => dirty = true),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: _settingsColumns(
                  wide: constraints.maxWidth >= 900,
                  sections: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section('1', '開放服務', '選擇客人可以在預約時提出的用藥類型。', [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            '提供用藥協助',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            setting['enabled'] == true
                                ? '客人可在預約時提出需求，雙方確認後才執行。'
                                : '目前未開放，客人預約時不會出現填寫欄位。',
                          ),
                          value: setting['enabled'] == true,
                          onChanged: (value) =>
                              change(() => setting['enabled'] = value),
                        ),
                        if (setting['enabled'] == true) ...[
                          const Divider(height: 28),
                          _ruleSwitch(
                            '同一筆安排可複選用藥類型',
                            '關閉後每筆只選一種類型；可另外新增安排。費用依下方收費設定計算。',
                            'allowMultipleTypesPerArrangement',
                          ),
                          Text(
                            '接受的服務 · 已選 ${types.length} 項',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, box) => Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: medicationTypes.entries.map((entry) {
                                final selected = types.contains(entry.key);
                                final color = Theme.of(
                                  context,
                                ).colorScheme.primary;
                                return SizedBox(
                                  width:
                                      (box.maxWidth -
                                          (box.maxWidth >= 700 ? 20 : 10)) /
                                      (box.maxWidth >= 700 ? 3 : 2),
                                  child: Material(
                                    color: selected
                                        ? color.withValues(alpha: .07)
                                        : Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: selected
                                            ? color.withValues(alpha: .6)
                                            : const Color(0xFFE1E5ED),
                                      ),
                                    ),
                                    child: CheckboxListTile(
                                      dense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(
                                        entry.value,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                      value: selected,
                                      onChanged: (value) => change(() {
                                        value == true
                                            ? types.add(entry.key)
                                            : types.remove(entry.key);
                                      }),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ]),
                      if (setting['enabled'] == true) ...[
                        _section('2', '可安排時間', '預約時供客人選擇的照護時段。', [
                          for (var i = 0; i < windows.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _timeButton(i, 'start', '開始時間'),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Text('至'),
                                  ),
                                  Expanded(
                                    child: _timeButton(i, 'end', '結束時間'),
                                  ),
                                  if (windows.length > 1)
                                    IconButton(
                                      tooltip: '刪除此時段',
                                      onPressed: () =>
                                          change(() => windows.removeAt(i)),
                                      icon: const Icon(Icons.close, size: 20),
                                    ),
                                ],
                              ),
                            ),
                          if (windows.length < 4)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => change(
                                  () => windows.add({
                                    'start': '09:00',
                                    'end': '21:00',
                                  }),
                                ),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('新增照護時段'),
                              ),
                            ),
                          const SizedBox(height: 8),
                          medInput(note, '給客人的服務說明（選填）', lines: 3),
                        ]),
                        _section('3', '收費與結算', '設定計價單位、收款時機與費用調整。', [
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 19,
                                  color: Color(0xFFA4563D),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    medicationDiscountRule,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: Color(0xFF80563E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          LayoutBuilder(
                            builder: (context, box) => Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: medicationModes.entries.map((entry) {
                                final selected = setting['mode'] == entry.key;
                                final color = Theme.of(
                                  context,
                                ).colorScheme.primary;
                                const descriptions = {
                                  'free': '提供服務，不另收費',
                                  'visit': '每隻貓按用藥時間計次',
                                  'day': '每隻貓按用藥的住宿日計費',
                                  'quote': '看過需求後再報價',
                                };
                                return SizedBox(
                                  width: (box.maxWidth - 10) / 2,
                                  child: Material(
                                    color: selected
                                        ? color.withValues(alpha: .07)
                                        : Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: selected
                                            ? color
                                            : const Color(0xFFE1E5ED),
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => change(
                                        () => setting['mode'] = entry.key,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  selected
                                                      ? Icons
                                                            .radio_button_checked
                                                      : Icons.radio_button_off,
                                                  size: 19,
                                                  color: selected
                                                      ? color
                                                      : Colors.grey,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    entry.value,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              descriptions[entry.key]!,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF667085),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (!['free', 'quote'].contains(setting['mode'])) ...[
                            medInput(
                              price,
                              '每隻貓／每${_medPriceUnit(setting['mode'])}費用（元）',
                              required: true,
                              number: true,
                            ),
                            _hint(
                              '${_medCountRule(setting)}\n'
                              "${setting['mode'] == 'visit' ? '例：一隻貓一天安排兩個時間，每次 50 元，當天共 100 元。' : '例：一隻貓在一個住宿日安排兩次同類型用藥，每日 50 元，當天共 50 元。'}",
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (['visit', 'day'].contains(setting['mode'])) ...[
                            DropdownButtonFormField<String>(
                              initialValue:
                                  setting['paymentTiming'] == 'advance'
                                  ? 'advance'
                                  : 'checkout',
                              decoration: const InputDecoration(
                                labelText: '用藥費何時收取',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'advance',
                                  child: Text('預約先收預估費用'),
                                ),
                                DropdownMenuItem(
                                  value: 'checkout',
                                  child: Text('退房時按實際結果收費'),
                                ),
                              ],
                              onChanged: (value) => change(
                                () => setting['paymentTiming'] = value,
                              ),
                            ),
                            _hint(medicationPaymentDescription(setting)),
                            const SizedBox(height: 12),
                          ],
                          if (setting['mode'] == 'quote')
                            _hint('客人先填寫用藥需求，店家再提出總報價，客人同意後生效。'),
                          if (setting['mode'] == 'free')
                            _hint('免收服務費；用藥安排仍須雙方確認。'),
                          if (setting['mode'] != 'free') ...[
                            _ruleSwitch(
                              '可拌入食物者免費',
                              '依原用藥指示可拌食時，不收此項服務費。',
                              'mixFree',
                            ),
                            _ruleSwitch(
                              '未成功不收費',
                              '依實際執行結果結算，未成功的服務不計費。',
                              'successOnly',
                            ),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: const Text(
                                '更多計費規則',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: const Text(
                                '有分項計費或包含次數時再設定',
                                style: TextStyle(fontSize: 12),
                              ),
                              children: [
                                _ruleSwitch(
                                  '不同用藥類型分開計費',
                                  setting['mode'] == 'day'
                                      ? '開啟後，同一隻貓在同一住宿日的不同用藥類型分開收費。'
                                      : '按次收費時，開啟後同一隻貓在同一時間的不同用藥類型各算一次。',
                                  'splitTypes',
                                ),
                                _limitControl(
                                  times,
                                  '設定每日包含次數',
                                  '超過設定次數，改由店家個別報價。',
                                  '每日包含次數',
                                ),
                                if (types.contains('oral'))
                                  _limitControl(
                                    pills,
                                    '設定每次包含顆數',
                                    '適用口服藥錠與膠囊，超過顆數另報價。',
                                    '每次包含顆數',
                                  ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ],
                        ]),
                        if (constraints.maxWidth < 900) _settingsPreview(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _settingsColumns({required bool wide, required Widget sections}) {
    if (!wide || setting['enabled'] != true) return sections;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        Expanded(child: sections),
        SizedBox(width: 290, child: _settingsPreview()),
      ],
    );
  }

  Widget _settingsPreview() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFEDF1FA),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.visibility_outlined, size: 18),
            SizedBox(width: 8),
            Text('客人看到的規則', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          medRule({
            ...setting,
            'price': int.tryParse(price.text) ?? 0,
            'includedTimes': int.tryParse(times.text) ?? 0,
            'includedPills': int.tryParse(pills.text) ?? 0,
          }),
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 6),
        const Text(
          '儲存後套用於新需求，既有訂單保留原規則。',
          style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
        ),
      ],
    ),
  );

  Widget _section(
    String step,
    String title,
    String subtitle,
    List<Widget> children,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE0E6F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                step,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Color(0xFF667085),
          ),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );
  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        height: 1.5,
        color: Color(0xFF667085),
      ),
    ),
  );
  Widget _ruleSwitch(String title, String subtitle, String field) =>
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, height: 1.5),
        ),
        value: setting[field] == true,
        onChanged: (v) => change(() => setting[field] = v),
      );
  Widget _limitControl(
    TextEditingController controller,
    String title,
    String subtitle,
    String label,
  ) {
    final enabled = (int.tryParse(controller.text) ?? 0) > 0;
    return Column(
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            enabled ? subtitle : '未設定門檻，特殊需求仍由店家評估。',
            style: const TextStyle(fontSize: 12),
          ),
          value: enabled,
          onChanged: (v) => change(() => controller.text = v ? '1' : '0'),
        ),
        if (enabled) medInput(controller, label, number: true),
      ],
    );
  }

  Widget _timeButton(int i, String field, String label) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: () => pickWindow(i, field),
    child: Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
        ),
        const SizedBox(height: 4),
        Text(
          '${windows[i][field]}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
  Widget _saveFooter() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE0E6F0))),
      ),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  saving
                      ? '正在儲存…'
                      : dirty
                      ? '有尚未儲存的變更'
                      : '設定已儲存',
                  style: TextStyle(
                    fontSize: 12,
                    color: dirty
                        ? const Color(0xFF946200)
                        : const Color(0xFF667085),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.check, size: 18),
                label: Text(saving ? '儲存中…' : '儲存設定'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> pickWindow(int i, String field) async {
    final parts = '${windows[i][field]}'.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
    );
    if (t != null) {
      change(
        () => windows[i][field] =
            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
      );
    }
  }
}
