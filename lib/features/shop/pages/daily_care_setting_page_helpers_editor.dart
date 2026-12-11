part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageEditor on _DailyCareSettingPageState {
  String get _sectionName => const ['回報規則', '照護內容', '外觀設定'][_tabIndex];

  Widget _sectionIntro(int index) {
    final dirty = _sectionDirty(index);
    final titles = ['先訂好提供方式', '決定要記錄的內容', '選一款照護日誌外觀'];
    final descriptions = [
      '住宿、安親與照片規則集中管理，依原本方案計價。',
      '分類選擇照護項目，固定紀錄保留，自訂項目也在這裡管理。',
      '快速套用後仍可逐項微調；尚未儲存的外觀不會影響客戶。',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              [
                Icons.rule_outlined,
                Icons.checklist_outlined,
                Icons.palette_outlined,
              ][index],
              color: const Color(0xFF3D6F9F),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[index],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descriptions[index],
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF596B7C),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dirty ? '本頁有尚未儲存的調整' : '本頁與已載入設定一致',
                  style: TextStyle(
                    fontSize: 11,
                    color: dirty
                        ? const Color(0xFFAC5B1D)
                        : const Color(0xFF557268),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulesAtAGlance(bool daycare) {
    String summary(
      bool enabled,
      String mode,
      int reports,
      DailyCarePaidPlan paid,
    ) {
      if (!enabled) return '尚未啟用';
      return switch (DailyCareReportMode.normalize(mode)) {
        DailyCareReportMode.paidAddon => '付費加購・${paid.reports} 場回報',
        DailyCareReportMode.includedByOffer => '依房型提供',
        _ => '固定提供・每日 $reports 場',
      };
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.hotel_outlined, size: 17),
          label: Text(
            '住宿：${summary(_enabled, _stayReportMode, _sessionCount, _stayPaidPlan)}',
          ),
        ),
        if (daycare)
          Chip(
            avatar: const Icon(Icons.wb_sunny_outlined, size: 17),
            label: Text(
              '安親：${summary(_daycareEnabled, _daycareReportMode, _daycareSessionCount, _daycarePaidPlan)}',
            ),
          ),
        Chip(
          avatar: const Icon(Icons.photo_outlined, size: 17),
          label: Text(_photoEnabled ? '回報照片已啟用' : '回報照片未啟用'),
        ),
      ],
    );
  }

  Widget _formatHint(String inputType) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEF4),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          DailyCareReportFormat.hintOf(inputType),
          style: const TextStyle(
            fontSize: 11,
            height: 1.3,
            color: Color(0xFF4A5B6B),
          ),
        ),
      ),
    );
  }

  Widget _saveBar() => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double barWidth = constraints.maxWidth > 1280
            ? 1280
            : constraints.maxWidth;
        final double buttonWidth = barWidth > 32 ? barWidth - 32 : barWidth;
        return Align(
          heightFactor: 1,
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: buttonWidth,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onPressed: _saving
                    ? null
                    : () => _save(section: _sectionForTab(_tabIndex)),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? '儲存中...' : '確認儲存此分頁',
                  textAlign: TextAlign.center,
                  semanticsLabel: '儲存$_sectionName',
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _tabButton(int index, String label) {
    final selected = _tabIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _requestTab(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEAEFFC) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? HotelAdminStyle.accent
                  : const Color(0xFF748095),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportRulesTab() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _shopStream(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<Map<String, dynamic>?> shopSnap,
          ) {
            final bool showDaycare = DaycareEnabled.isOn(shop: shopSnap.data);
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double viewport = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 1280;
                final double contentWidth = viewport > 1280 ? 1280 : viewport;
                final bool twoColumn = showDaycare && viewport >= 1000;
                final Widget stay = ShopTourAnchor(
                  ids: const [
                    'DailyCareSettingPage.0',
                    'DailyCareSettingPage.1',
                  ],
                  child: _buildStayRuleCard(),
                );
                final Widget daycare = showDaycare
                    ? _buildDaycareRuleCard()
                    : const SizedBox.shrink();
                final Widget rules = twoColumn
                    ? Row(
                        key: const Key('daily-care-rules-columns'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: stay),
                          const SizedBox(width: 18),
                          Expanded(child: daycare),
                        ],
                      )
                    : Column(
                        children: <Widget>[
                          stay,
                          if (showDaycare) ...<Widget>[
                            const SizedBox(height: 16),
                            daycare,
                          ],
                        ],
                      );
                final double height = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : 640;
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: contentWidth,
                    height: height,
                    child: ListView(
                      key: const Key('daily-care-rules-list'),
                      padding: const EdgeInsets.all(16),
                      children: <Widget>[
                        _sectionIntro(0),
                        const SizedBox(height: 12),
                        _rulesAtAGlance(showDaycare),
                        const SizedBox(height: 16),
                        rules,
                        const SizedBox(height: 16),
                        ShopTourAnchor(
                          ids: const ['DailyCareSettingPage.3'],
                          child: _buildPhotoRuleCard(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
    );
  }

  Widget _buildPhotoRuleCard() {
    return _SettingCard(
      title: '照片與保存',
      subtitle: '回報照片與保存期限由平台規則決定。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用回報照片'),
            value: _photoEnabled,
            onChanged: (bool value) {
              _updateSplitState(() {
                _photoEnabled = value;
              });
            },
          ),
          const Text('每場最多 3 張'),
          const SizedBox(height: 6),
          const Text('照片於服務實際結束後保留 24 小時'),
          const SizedBox(height: 6),
          const Text('到期自動清除'),
          const SizedBox(height: 6),
          const Text('照護紀錄將持續保留，僅照片會於保存期限結束後自動清除。'),
        ],
      ),
    );
  }

  Widget _buildContentTab(bool wide) {
    final Widget settings = ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _sectionIntro(1),
        const SizedBox(height: 12),
        const Text(
          '場次數量與名稱請在「回報規則」設定。此頁只編輯顧客日誌會出現的照護項目。',
          style: TextStyle(height: 1.4),
        ),
        const SizedBox(height: 12),
        Text(
          '已選 ${_enabledFields.length + _customFields.length} 項自選紀錄・另有 4 項固定紀錄',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry
                in _DailyCareSettingPageState._contentCategories.entries)
              ChoiceChip(
                key: ValueKey('daily-care-content-${entry.key}'),
                label: Text(entry.value),
                selected: _contentCategory == entry.key,
                onSelected: (_) =>
                    _updateSplitState(() => _contentCategory = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ShopTourAnchor(
          ids: const ['DailyCareSettingPage.2'],
          child: _buildFieldsCard(),
        ),
        if (!wide) ...<Widget>[
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => _openMobilePreview(),
            child: const Text('預覽照護日誌'),
          ),
        ],
      ],
    );
    return _splitEditor(wide: wide, settings: settings);
  }
}
