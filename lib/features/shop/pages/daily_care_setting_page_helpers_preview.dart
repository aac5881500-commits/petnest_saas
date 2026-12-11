part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPagePreview on _DailyCareSettingPageState {
  Widget _buildAppearanceTab(bool wide) {
    final settings = ListView(
      key: const Key('daily-care-appearance-list'),
      controller: _appearanceScroll,
      padding: EdgeInsets.all(wide ? 24 : 12),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in const {
              0: '快速模板',
              1: '背景與留白',
              2: '標題與照片',
              3: '分類版面',
            }.entries)
              ChoiceChip(
                key: ValueKey('daily-care-appearance-tab-${entry.key}'),
                label: Text(entry.value),
                selected: _appearancePane == entry.key,
                onSelected: (_) {
                  if (_appearanceScroll.hasClients) _appearanceScroll.jumpTo(0);
                  _updateSplitState(() => _appearancePane = entry.key);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_appearancePane == 0) _appearanceOverview(),
        if (_appearancePane == 1) ...[
          _buildAppearanceCard(pageOnly: true),
          const SizedBox(height: 12),
          _appearanceGeometryCard(),
        ],
        if (_appearancePane == 2) ...[
          ShopTourAnchor(
            ids: const ['DailyCareSettingPage.4'],
            child: _logoAndTypeCard(),
          ),
          const SizedBox(height: 12),
          _headerDisplayCard(),
          const SizedBox(height: 12),
          _headerAppearanceCard(_previewSetting()),
        ],
        if (_appearancePane == 3) _buildAppearanceCard(),
      ],
    );
    if (wide) {
      return Row(
        children: [
          SizedBox(
            width: MediaQuery.sizeOf(context).width >= 1400 ? 490 : 400,
            child: _desktopPreviewPane(),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: settings),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('care-mobile-templates'),
                  label: const Text('模板與設定'),
                  selected: !_mobileAppearancePreview,
                  onSelected: (_) =>
                      _updateSplitState(() => _mobileAppearancePreview = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('care-mobile-canvas'),
                  label: const Text('即時預覽'),
                  selected: _mobileAppearancePreview,
                  onSelected: (_) =>
                      _updateSplitState(() => _mobileAppearancePreview = true),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _mobileAppearancePreview ? _desktopPreviewPane() : settings,
        ),
      ],
    );
  }

  Widget _splitEditor({required bool wide, required Widget settings}) {
    if (!wide) {
      return settings;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: _desktopPreviewPane()),
        const VerticalDivider(width: 1),
        Expanded(child: settings),
      ],
    );
  }

  Widget _desktopPreviewPane() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _shopStream(),
      builder:
          (BuildContext context, AsyncSnapshot<Map<String, dynamic>?> snap) {
            if (snap.data != null) _previewShopData = snap.data!;
            final String shopName =
                (snap.data?['name'] ?? snap.data?['shopName'] ?? '')
                    .toString()
                    .trim();
            final String shopLogo = (snap.data?['logoUrl'] ?? '')
                .toString()
                .trim();
            return _desktopPreviewBody(shopName: shopName, shopLogo: shopLogo);
          },
    );
  }

  Widget _desktopPreviewBody({
    required String shopName,
    required String shopLogo,
  }) {
    final DailyCareSettingModel preview = _previewSetting();
    if (_tabIndex == 2) {
      final candidate = _inspectedPreset?.apply(preview) ?? preview;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '回報編排畫布',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  _inspectedPreset == null
                      ? '示意資料・套用後記得儲存'
                      : '預覽 ${_inspectedPreset!.name}・尚未套用',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6, bottom: 4),
                  child: Text(
                    '已送出的回報保留原版型；儲存後的新外觀套用於尚未送出的回報。',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    FilterChip(
                      label: Text(_previewPhotos ? '有照片' : '無照片'),
                      selected: _previewPhotos,
                      onSelected: (v) =>
                          _updateSplitState(() => _previewPhotos = v),
                    ),
                    if (_shopDaycareOn)
                      FilterChip(
                        label: const Text('安親示意'),
                        selected: _previewDaycare,
                        onSelected: (v) =>
                            _updateSplitState(() => _previewDaycare = v),
                      ),
                    if (_inspectedPreset != null)
                      TextButton(
                        onPressed: () =>
                            _updateSplitState(() => _inspectedPreset = null),
                        child: const Text('取消預覽'),
                      ),
                    if (_inspectedPreset != null)
                      FilledButton.tonal(
                        onPressed: () =>
                            _applyAppearanceTemplate(_inspectedPreset!),
                        child: const Text('套用此模板'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: DailyCareFullJournalPreview(
                  key: const ValueKey('care-inline-canvas'),
                  setting: candidate,
                  isDaycare: _previewDaycare,
                  sessionLabels: const [],
                  sessionIndex: 0,
                  showPhotos: _previewPhotos,
                  canvasOnly: true,
                  shopName: shopName,
                  shopLogoUrl: shopLogo,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ChoiceChip(
                label: const Text('住宿示意'),
                selected: !_previewDaycare,
                onSelected: (_) =>
                    _updateSplitState(() => _previewDaycare = false),
              ),
              if (_shopDaycareOn)
                ChoiceChip(
                  label: const Text('安親示意'),
                  selected: _previewDaycare,
                  onSelected: (_) =>
                      _updateSplitState(() => _previewDaycare = true),
                ),
              for (final DailyCarePreviewPhoneSize phone
                  in DailyCarePreviewPhoneSize.all)
                ChoiceChip(
                  label: Text(
                    '${phone.label} ${phone.size.width.toInt()}×${phone.size.height.toInt()}',
                  ),
                  selected: _previewPhoneSize.id == phone.id,
                  onSelected: (_) {
                    _updateSplitState(() {
                      _previewPhoneSize = phone;
                    });
                  },
                ),
              FilterChip(
                label: const Text('單日模式'),
                selected: _previewSingleDay,
                onSelected: (bool selected) {
                  _updateSplitState(() {
                    _previewSingleDay = selected;
                  });
                },
              ),
              FilterChip(
                label: const Text('單場模式'),
                selected: _previewSingleSession,
                onSelected: (bool selected) {
                  _updateSplitState(() {
                    _previewSingleSession = selected;
                  });
                },
              ),
              ChoiceChip(
                label: Text(_previewPhotos ? '有照片' : '無照片'),
                selected: _previewPhotos,
                onSelected: (_) {
                  _updateSplitState(() {
                    _previewPhotos = !_previewPhotos;
                  });
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: DailyCareFullJournalPreview(
            setting: preview,
            isDaycare: _previewDaycare,
            sessionLabels: const <String>[],
            sessionIndex: 0,
            showPhotos: _previewPhotos,
            usePhoneFrame: true,
            shopName: shopName,
            shopLogoUrl: shopLogo,
            phoneSize: _previewPhoneSize,
            singleDayMode: _previewSingleDay,
            singleSessionMode: _previewSingleSession,
          ),
        ),
      ],
    );
  }

  Future<void> _openMobilePreview() async {
    final DailyCareSettingModel preview = _previewSetting();
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return Scaffold(
            appBar: AppBar(title: const Text('照護日誌預覽')),
            body: DailyCareFullJournalPreview(
              setting: preview,
              isDaycare: _previewDaycare,
              sessionLabels: const <String>[],
              sessionIndex: 0,
              showPhotos: _previewPhotos,
              usePhoneFrame: false,
              shopName:
                  (_previewShopData['name'] ??
                          _previewShopData['shopName'] ??
                          '')
                      .toString(),
              shopLogoUrl: (_previewShopData['logoUrl'] ?? '').toString(),
              singleDayMode: _previewSingleDay,
              singleSessionMode: _previewSingleSession,
            ),
          );
        },
      ),
    );
  }
}
