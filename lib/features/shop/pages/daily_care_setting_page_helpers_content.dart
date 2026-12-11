part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageContent on _DailyCareSettingPageState {
  Future<void> _pickCustomFieldIcon(DailyCareCustomField field) async {
    final selected = await showDialog<DailyCareCustomField>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DailyCareFieldIconPicker(shopId: widget.shopId, field: field),
    );
    if (selected == null || !mounted) return;
    _updateSplitState(
      () => _customFields = _customFields
          .map((item) => item.id == field.id ? selected : item)
          .toList(),
    );
  }

  Future<void> _showAddCustomFieldDialog(String category) async {
    if (category == 'food' || category == 'toilet') {
      return;
    }
    final TextEditingController nameController = TextEditingController();

    String inputType = 'yesNo';

    final DailyCareCustomField? result = await showDialog<DailyCareCustomField>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('新增自訂照護項目'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '項目名稱',
                      hintText: '例如：吃藥、梳毛、精神狀況',
                      helperText: '新增後可點項目旁的圖示設定，或上傳自己的小圖。',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: inputType,
                    decoration: const InputDecoration(
                      labelText: '填寫方式',
                      border: OutlineInputBorder(),
                    ),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem(value: 'yesNo', child: Text('有 / 無')),
                      DropdownMenuItem(
                        value: 'amount',
                        child: Text('無 / 少 / 一般 / 多'),
                      ),
                      DropdownMenuItem(
                        value: 'condition',
                        child: Text('正常 / 偏少 / 偏多 / 異常'),
                      ),
                      DropdownMenuItem(value: 'text', child: Text('自由文字')),
                    ],
                    onChanged: (String? value) {
                      if (value == null) return;

                      setDialogState(() {
                        inputType = value;
                      });
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    final String name = nameController.text.trim();

                    if (name.isEmpty) {
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      DailyCareCustomField(
                        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                        label: name,
                        category: category,
                        inputType: inputType,
                      ),
                    );
                  },
                  child: const Text('新增'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    if (result == null || !mounted) return;

    _updateSplitState(() {
      _customFields.add(result);
    });
  }

  Widget _buildFieldCategory({
    required String title,
    required String category,
    required IconData icon,
    required List<_CareFieldOption> builtInFields,
    bool allowCustom = true,
  }) {
    final List<DailyCareCustomField> customFields = _customFields
        .where((DailyCareCustomField field) => field.category == category)
        .toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: const Color(0xFF3D6F9F)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (allowCustom)
                TextButton.icon(
                  onPressed: () {
                    _showAddCustomFieldDialog(category);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('新增'),
                ),
            ],
          ),

          for (final _CareFieldOption option in builtInFields)
            option.fixed
                ? ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: DailyCareFieldIcon(
                      fieldKey: option.key,
                      setting: _draftSetting(),
                    ),
                    title: Text(option.label),
                    subtitle: _formatHint(option.inputType),
                  )
                : CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    secondary: DailyCareFieldIcon(
                      fieldKey: option.key,
                      setting: _draftSetting(),
                    ),
                    title: Text(option.label),
                    subtitle: _formatHint(option.inputType),
                    value: _enabledFields.contains(option.key),
                    onChanged: (bool? value) {
                      _updateSplitState(() {
                        if (value == true) {
                          _enabledFields.add(option.key);
                        } else {
                          _enabledFields.remove(option.key);
                        }
                      });
                    },
                  ),

          if (allowCustom)
            for (final DailyCareCustomField field in customFields)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconButton(
                  key: ValueKey('custom-field-icon-${field.id}'),
                  tooltip: '設定圖示',
                  onPressed: () => _pickCustomFieldIcon(field),
                  icon: DailyCareFieldIcon(
                    fieldKey: field.id,
                    setting: _draftSetting(),
                    size: 26,
                  ),
                ),
                title: Text(field.label),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _formatHint(field.inputType),
                    TextButton(
                      onPressed: () => _pickCustomFieldIcon(field),
                      child: Text(
                        field.iconKey.isEmpty && field.iconUrl.isEmpty
                            ? '設定圖示'
                            : '更換圖示',
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: '刪除自訂項目',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    _updateSplitState(() {
                      _customFields.removeWhere(
                        (DailyCareCustomField item) => item.id == field.id,
                      );
                    });
                  },
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildFieldsCard() {
    final categories = <(String, Widget)>[
      (
        'environment',
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F7FC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('環境狀況', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.thermostat_outlined),
                title: Text('室內溫度'),
              ),
              _formatHint(DailyCareReportFormat.temperature),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.water_drop_outlined),
                title: Text('室內濕度'),
              ),
              _formatHint(DailyCareReportFormat.humidity),
              const SizedBox(height: 8),
              const Text(
                '溫度與濕度固定存在於環境狀況，不可關閉。',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
      (
        'toilet',
        _buildFieldCategory(
          title: '大小便狀況',
          category: 'toilet',
          icon: Icons.health_and_safety_outlined,
          allowCustom: false,
          builtInFields: _DailyCareSettingPageState._fieldOptions
              .where(
                (_CareFieldOption item) =>
                    <String>['stool', 'urine'].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'food',
        _buildFieldCategory(
          title: '飲食與飲水',
          category: 'food',
          icon: Icons.restaurant_outlined,
          allowCustom: false,
          builtInFields: _DailyCareSettingPageState._fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'water',
                  'dryFood',
                  'wetFood',
                  'snack',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'activity',
        _buildFieldCategory(
          title: '活動與玩樂',
          category: 'activity',
          icon: Icons.sports_esports_outlined,
          builtInFields: _DailyCareSettingPageState._fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'wandToy',
                  'scratchBoard',
                  'jumpPlatform',
                  'toyBall',
                  'catHouse',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'relax',
        _buildFieldCategory(
          title: '放鬆與用品',
          category: 'relax',
          icon: Icons.eco_outlined,
          builtInFields: _DailyCareSettingPageState._fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'catnip',
                  'silverVine',
                  'catGrass',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'other',
        _buildFieldCategory(
          title: '文字紀錄',
          category: 'other',
          icon: Icons.notes_outlined,
          builtInFields: _DailyCareSettingPageState._fieldOptions
              .where((_CareFieldOption item) => item.key == 'generalNote')
              .toList(),
        ),
      ),
    ];
    final visible = categories
        .where(
          (item) => _contentCategory == 'all' || item.$1 == _contentCategory,
        )
        .toList();
    return _SettingCard(
      title: '照護紀錄欄位',
      subtitle: '環境狀況的溫度與濕度、大小便狀況的大便與尿尿為固定紀錄，不可關閉。',
      child: LayoutBuilder(
        builder: (context, c) {
          final columns = _contentCategory == 'all' && c.maxWidth >= 620
              ? 2
              : 1;
          final width = (c.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 0,
            children: [
              for (final item in visible)
                SizedBox(width: width, child: item.$2),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDaycareCareCard() {
    return _SettingCard(
      title: '安親照護回報',
      subtitle: '開啟後，可在今日安親看板與安親訂單詳細填寫本次安親回報。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用安親照護回報'),
            subtitle: const Text('開啟後，可在今日安親看板與安親訂單詳細填寫本次安親回報。'),
            value: _daycareEnabled,
            onChanged: (bool value) {
              _updateSplitState(() {
                _daycareEnabled = value;
              });
            },
          ),
          if (_daycareEnabled) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              '每筆安親回報次數',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(value: 1, label: Text('1 次')),
                ButtonSegment<int>(value: 2, label: Text('2 次')),
                ButtonSegment<int>(value: 3, label: Text('3 次')),
              ],
              selected: <int>{_daycareSessionCount},
              onSelectionChanged: (Set<int> values) {
                if (values.isEmpty) {
                  return;
                }
                _updateSplitState(() {
                  _daycareSessionCount = values.first;
                });
              },
            ),
            const SizedBox(height: 8),
            Text(
              '回報名稱使用上方「照護紀錄名稱」的第 1～$_daycareSessionCount 個。',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotoCard() {
    return _SettingCard(
      title: '照護照片',
      subtitle: '照片會使用壓縮預覽圖顯示，下載版會控制尺寸以降低儲存與流量成本。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用照護照片'),
            value: _photoEnabled,
            onChanged: (bool value) {
              _updateSplitState(() {
                _photoEnabled = value;
              });
            },
          ),
          const Divider(),
          const Text(
            '每房每天最多 6 張（不乘寵物數、不乘場次）。同房寵物共用額度。',
            style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadCard() {
    return _SettingCard(
      title: '實際結束後下載期限',
      subtitle: _shopDaycareOn
          ? '住宿以實際退房、安親以實際結束起算 24 小時。不從上傳或預定時間起算，補退款也不延長。檔案由後續排程清除，不保證第 24 小時整點已全部刪除。'
          : '住宿以實際退房起算 24 小時。不從上傳或預定時間起算，補退款也不延長。檔案由後續排程清除，不保證第 24 小時整點已全部刪除。',
      child: const Text('固定保留 24 小時，此期限由平台統一，確認儲存時仍會一併寫入設定。'),
    );
  }
}
