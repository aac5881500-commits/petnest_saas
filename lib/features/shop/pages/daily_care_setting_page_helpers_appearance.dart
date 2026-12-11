part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageAppearance on _DailyCareSettingPageState {
  void _setAppearanceDraft(DailyCareSettingModel value) {
    _logoVisible = value.logoVisible;
    _textColorKey = value.textColorKey;
    _accentColorKey = value.accentColorKey;
    _iconSize = value.iconSize;
    _iconColorKey = value.iconColorKey;
    _cardRadius = value.cardRadius;
    _cardPadding = value.cardPadding;
    _journalTemplate = value.journalTemplate;
    _cardGap = value.cardGap;
    _showCardBorder = value.showCardBorder;
    _photoRadius = value.photoRadius;
    _backgroundType = value.backgroundType;
    _backgroundColorKey = value.backgroundColorKey;
    _backgroundImageUrl = value.backgroundImageUrl;
    _backgroundImagePath = value.backgroundImagePath;
    _backgroundImageFit = value.backgroundImageFit;
    _backgroundImageFade = value.backgroundImageFade;
    _pageBackgroundSource = value.resolvedPageBackgroundSource;
    _pageBackgroundAssetId = value.pageBackgroundAssetId;
    _cardBackgroundType = value.cardBackgroundType;
    _cardBackgroundPreset = value.cardBackgroundPreset;
    _cardBackgroundImageUrl = value.cardBackgroundImageUrl;
    _cardBackgroundImagePath = value.cardBackgroundImagePath;
    _cardBackgroundImageFit = value.cardBackgroundImageFit;
    _cardBackgroundImageFade = value.cardBackgroundImageFade;
    _cardDefaultSurfaceMode = value.resolvedCardDefaultSurfaceMode;
    _cardDefaultBackgroundAssetId = value.cardDefaultBackgroundAssetId;
    _journalDisplay = value.journalDisplay;
    _journalCards = value.resolvedJournalCards;
    _journalHeader = value.journalHeader;
  }

  void _applyAppearanceTemplate(DailyCareAppearancePreset preset) {
    if (_saving) return;
    final before = _previewSetting();
    _updateSplitState(() {
      _appearanceBeforeTemplate = before;
      _setAppearanceDraft(preset.apply(before));
      _lastAppearancePreset = preset;
      _inspectedPreset = null;
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  Future<void> _previewAppearanceTemplate(
    DailyCareAppearancePreset preset,
  ) async {
    _updateSplitState(() {
      _inspectedPreset = preset;
      _mobileAppearancePreview = true;
    });
  }

  Widget _appearanceOverview() {
    final match = matchingDailyCareAppearance(_previewSetting());
    return _SettingCard(
      title: '快速模板',
      subtitle: '點選同頁預覽，套用只改底板與排版。此處為示範資料；正式回報顯示實際填寫內容與照片。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '目前外觀：${match?.name ?? (_lastAppearancePreset == null ? '自訂外觀' : '${_lastAppearancePreset!.name}・已微調')}',
            key: const Key('daily-care-appearance-status'),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF3D6F9F),
            ),
          ),
          const SizedBox(height: 12),
          DailyCareAppearancePresetPicker(
            setting: _previewSetting(),
            selectedId:
                _inspectedPreset?.id ??
                matchingDailyCareAppearance(_previewSetting())?.id ??
                '',
            enabled: !_saving,
            onPreview: _previewAppearanceTemplate,
            onApply: _applyAppearanceTemplate,
          ),
          if (_appearanceBeforeTemplate != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton.icon(
                key: const Key('undo-daily-care-template'),
                icon: const Icon(Icons.undo),
                label: const Text('還原套用前外觀'),
                onPressed: _saving
                    ? null
                    : () => _updateSplitState(() {
                        _setAppearanceDraft(_appearanceBeforeTemplate!);
                        _appearanceBeforeTemplate = null;
                        _lastAppearancePreset = null;
                      }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _appearanceGeometryCard() => _SettingCard(
    title: '卡片形狀與留白',
    subtitle: '套用到客戶日誌與這裡的即時預覽。',
    child: Column(
      children: [
        for (final item in [
          ('卡片圓角', _cardRadius, 8.0, 28.0),
          ('卡片內距', _cardPadding, 8.0, 20.0),
          ('卡片間距', _cardGap, 4.0, 24.0),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.$1} ${item.$2.round()}'),
              Slider(
                key: ValueKey('daily-care-geometry-${item.$1}'),
                value: item.$2,
                min: item.$3,
                max: item.$4,
                onChanged: _saving
                    ? null
                    : (v) => _updateSplitState(() {
                        switch (item.$1) {
                          case '卡片圓角':
                            _cardRadius = v;
                          case '卡片內距':
                            _cardPadding = v;
                          default:
                            _cardGap = v;
                        }
                      }),
              ),
            ],
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('顯示卡片細框線'),
          value: _showCardBorder,
          onChanged: _saving
              ? null
              : (v) => _updateSplitState(() => _showCardBorder = v),
        ),
      ],
    ),
  );

  Widget _buildAppearanceCard({bool pageOnly = false}) {
    final bool legacyPageImage =
        _pageBackgroundSource != DailyCareJournalTheme.pageSourceLibrary &&
        _backgroundType == DailyCareJournalTheme.typeImage &&
        _backgroundImageUrl.trim().isNotEmpty;
    final bool showPageImageOptions =
        _pageBackgroundSource == DailyCareJournalTheme.pageSourceLibrary ||
        legacyPageImage;
    final bool showCardImageOptions =
        _cardDefaultSurfaceMode == DailyCareJournalCardStyle.surfaceLibrary;

    return _SettingCard(
      title: pageOnly ? '整頁背景' : '卡片預設與個別外觀',
      subtitle: '整頁、卡片預設與單卡外觀分開設定。背景圖只能從平台圖庫套用。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (pageOnly) ...<Widget>[
            const Text(
              '整頁背景',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              '選項：系統預設、內建單色、套用圖庫。',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                      DailyCareJournalTheme.pageSourceSystem,
                  label: '系統預設',
                  color: const Color(0xFFF5F6F8),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceSystem;
                      _backgroundType = DailyCareJournalTheme.typeSystem;
                      _pageBackgroundAssetId = '';
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorWarm,
                  label: '暖米色',
                  color: const Color(0xFFF6EFE4),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorWarm;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorBlue,
                  label: '淡藍色',
                  color: const Color(0xFFE8F1F8),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorBlue;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorPink,
                  label: '淡粉色',
                  color: const Color(0xFFF8E9EE),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorPink;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorGreen,
                  label: '淡綠色',
                  color: const Color(0xFFE8F3EA),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorGreen;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                      DailyCareJournalTheme.pageSourceLibrary,
                  label: '套用圖庫',
                  color: const Color(0xFFEDE7F6),
                  onTap: () {
                    _updateSplitState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceLibrary;
                      _backgroundType = DailyCareJournalTheme.typeSystem;
                    });
                    _pickPageAsset();
                  },
                ),
              ],
            ),
            if (legacyPageImage)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  '目前仍使用舊版店家背景圖。選擇上方選項後，會改用系統預設、單色或平台圖庫。',
                  style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                ),
              ),
            if (showPageImageOptions) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickPageAsset,
                icon: const Icon(Icons.collections_outlined),
                label: Text(
                  _pageBackgroundAssetId.isEmpty ? '選擇圖庫圖片' : '重新選擇圖庫圖片',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '圖片顯示方式',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _backgroundImageFit,
                onChanged: (String? value) {
                  if (value == null) return;
                  _updateSplitState(() {
                    _backgroundImageFit = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitCover,
                      title: Text('填滿畫面'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitContain,
                      title: Text('完整顯示'),
                    ),
                  ],
                ),
              ),
              const Text(
                '背景淡化程度',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _backgroundImageFade,
                onChanged: (String? value) {
                  if (value == null) return;
                  _updateSplitState(() {
                    _backgroundImageFade = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeNone,
                      title: Text('原圖'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeLight,
                      title: Text('淡化'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeHeavy,
                      title: Text('很淡'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
          if (!pageOnly) ...<Widget>[
            const Text(
              '卡片預設外觀',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              '所有照護內容卡的預設背景。單色使用現有色卡。',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String mode in <String>[
                  DailyCareJournalCardStyle.surfaceSolid,
                  DailyCareJournalCardStyle.surfaceTransparent,
                  DailyCareJournalCardStyle.surfaceFrosted,
                  DailyCareJournalCardStyle.surfaceLibrary,
                ])
                  ChoiceChip(
                    label: Text(DailyCareJournalCardStyle.surfaceLabel(mode)),
                    selected: _cardDefaultSurfaceMode == mode,
                    onSelected: (_) {
                      _updateSplitState(() {
                        _cardDefaultSurfaceMode = mode;
                        if (mode != DailyCareJournalCardStyle.surfaceLibrary) {
                          _cardBackgroundType =
                              DailyCareJournalTheme.cardTypeSolid;
                        }
                      });
                      if (mode == DailyCareJournalCardStyle.surfaceLibrary) {
                        _pickDefaultCardAsset();
                      }
                    },
                  ),
              ],
            ),
            if (showCardImageOptions) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickDefaultCardAsset,
                icon: const Icon(Icons.collections_outlined),
                label: Text(
                  _cardDefaultBackgroundAssetId.isEmpty
                      ? '選擇卡片圖庫圖片'
                      : '重新選擇卡片圖庫圖片',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '卡片圖片顯示方式',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _cardBackgroundImageFit,
                onChanged: (String? value) {
                  if (value == null) return;
                  _updateSplitState(() {
                    _cardBackgroundImageFit = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitCover,
                      title: Text('填滿卡片'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitContain,
                      title: Text('完整顯示'),
                    ),
                  ],
                ),
              ),
              const Text(
                '卡片圖片淡化程度',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _cardBackgroundImageFade,
                onChanged: (String? value) {
                  if (value == null) return;
                  _updateSplitState(() {
                    _cardBackgroundImageFade = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeNone,
                      title: Text('原圖'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeLight,
                      title: Text('淡化'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeHeavy,
                      title: Text('很淡'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            _cardLayoutEditorCard(),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _headerAppearanceCard(DailyCareSettingModel preview) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7D7C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '頁首卡片外觀',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '套用到日期選擇、場次選擇與房間基本資訊。與照護內容分類卡分開設定。',
            style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text('文字顏色', style: TextStyle(fontWeight: FontWeight.w700)),
          RadioGroup<String>(
            groupValue: _journalHeader.inkMode,
            onChanged: (String? value) {
              if (value == null) return;
              _updateSplitState(() {
                _journalHeader = _journalHeader.copyWith(inkMode: value);
              });
            },
            child: const Column(
              children: <Widget>[
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkAuto,
                  title: Text('自動'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkDark,
                  title: Text('深色'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkLight,
                  title: Text('淺色'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkCustom,
                  title: Text('自訂顏色'),
                ),
              ],
            ),
          ),
          if (_journalHeader.inkMode == DailyCareJournalCardStyle.inkCustom)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final int color in const <int>[
                    0xFF3A332C,
                    0xFF2F5D50,
                    0xFF3D6F9F,
                    0xFFC47A4A,
                    0xFFF6F0E6,
                  ])
                    InkWell(
                      onTap: () {
                        _updateSplitState(() {
                          _journalHeader = _journalHeader.copyWith(
                            inkColorArgb: color,
                          );
                        });
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(color),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _journalHeader.inkColorArgb == color
                                ? Colors.black87
                                : Colors.black26,
                            width: _journalHeader.inkColorArgb == color ? 2 : 1,
                          ),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final int argb = _journalHeader.inkColorArgb == 0
                          ? DailyCareInk.dark.toARGB32()
                          : _journalHeader.inkColorArgb;
                      final int? next = await showStoreBannerColorPicker(
                        context,
                        initial: Color(argb),
                      );
                      if (next == null || !mounted) {
                        return;
                      }
                      _updateSplitState(() {
                        _journalHeader = _journalHeader.copyWith(
                          inkColorArgb: next,
                        );
                      });
                    },
                    icon: const Icon(Icons.palette_outlined, size: 18),
                    label: const Text('色盤'),
                  ),
                ],
              ),
            ),
          const Text('卡片顯示', style: TextStyle(fontWeight: FontWeight.w700)),
          RadioGroup<bool>(
            groupValue: _journalHeader.useCardBackground,
            onChanged: (bool? value) {
              if (value == null) return;
              _updateSplitState(() {
                _journalHeader = _journalHeader.copyWith(
                  useCardBackground: value,
                );
              });
            },
            child: const Column(
              children: <Widget>[
                RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text('純色卡片'),
                ),
                RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text('使用目前選擇的卡片背景圖片'),
                ),
              ],
            ),
          ),
          Text(
            preview.journalHeader.useCardBackground
                ? '頁首卡會套用目前內容卡片的圖片、填滿／完整顯示與淡化程度。'
                : '頁首卡維持原本淺奶油底與深色文字，舊店家外觀不變。',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _appearanceChoice({
    required bool selected,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 88,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF3D6F9F) : Colors.black12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Container(
              height: 36,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
