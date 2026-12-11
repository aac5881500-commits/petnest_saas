part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageCards on _DailyCareSettingPageState {
  Widget _logoAndTypeCard() {
    return _SettingCard(
      title: '品牌與文字',
      subtitle: '預設使用店家 LOGO。還原預設後仍是本機草稿，需確認儲存才生效。',
      child: Column(
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('顯示店家 LOGO'),
            value: _logoVisible,
            onChanged: (bool value) {
              _updateSplitState(() {
                _logoVisible = value;
              });
            },
          ),
          TextButton(
            onPressed: () {
              _updateSplitState(() {
                _logoVisible = true;
                _journalTemplate = '';
                _cardRadius = 16;
                _cardPadding = 12;
                _cardGap = 12;
                _photoRadius = 10;
                _backgroundType = DailyCareJournalTheme.typeSystem;
                _pageBackgroundSource = DailyCareJournalTheme.pageSourceSystem;
                _pageBackgroundAssetId = '';
                _cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
                _cardBackgroundPreset = DailyCareJournalTheme.cardPresetNone;
                _cardDefaultSurfaceMode =
                    DailyCareJournalCardStyle.surfaceSolid;
                _cardDefaultBackgroundAssetId = '';
              });
            },
            child: const Text('還原預設（本機草稿）'),
          ),
        ],
      ),
    );
  }

  Widget _headerDisplayCard() {
    Widget switchRow(String title, bool value, ValueChanged<bool> onChanged) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        value: value,
        onChanged: (bool next) {
          _updateSplitState(() => onChanged(next));
        },
      );
    }

    return _SettingCard(
      title: '頁首與顯示內容',
      subtitle: '店名固定顯示。Logo 顯示與否只由上方「顯示店家 LOGO」控制。',
      child: Column(
        children: <Widget>[
          switchRow('顯示照護照片區', _journalDisplay.showPhotoSection, (bool v) {
            _journalDisplay = _journalDisplay.copyWith(showPhotoSection: v);
          }),
        ],
      ),
    );
  }

  Widget _cardLayoutEditorCard() {
    final List<DailyCareJournalCardLayout> rows =
        DailyCareJournalCardLayout.sorted(_journalCards);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          '各卡片個別外觀',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          '點卡片展開設定。每張卡可跟隨預設，或改為單色、透明、霧化或套用圖庫。',
          style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 10),
        for (int index = 0; index < rows.length; index++)
          _cardLayoutRow(rows[index], index, rows.length),
      ],
    );
  }

  void _patchCard(DailyCareJournalCardLayout item) {
    _journalCards = Map<String, DailyCareJournalCardLayout>.from(_journalCards)
      ..[item.key] = item;
  }

  Widget _cardLayoutRow(DailyCareJournalCardLayout item, int index, int total) {
    final bool pinned = item.isPinned;
    final bool expanded = _expandedJournalCardKey == item.key;
    final String bgLabel = DailyCareJournalCardStyle.surfaceLabel(
      item.resolvedSurfaceMode == DailyCareJournalCardStyle.backgroundPreset
          ? DailyCareJournalCardStyle.surfaceLibrary
          : item.surfaceMode.trim().isEmpty
          ? DailyCareJournalCardStyle.surfaceFollow
          : item.surfaceMode,
    );
    final String widthLabel = pinned || item.isHalf ? '半寬' : '滿寬';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: () {
              _updateSplitState(() {
                _expandedJournalCardKey = expanded ? null : item.key;
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${DailyCareJournalCardKeys.labelOf(item.key)}　｜　$widthLabel　｜　$bgLabel　｜　文字：${DailyCareJournalCardStyle.inkLabel(item.inkMode)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (!pinned)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('顯示此卡'),
                      value: item.visible,
                      onChanged: (bool value) {
                        _updateSplitState(() {
                          _patchCard(item.copyWith(visible: value));
                        });
                      },
                    )
                  else
                    const Text(
                      '固定卡片，不可隱藏。',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  if (!pinned)
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('滿寬'),
                          selected: !item.isHalf,
                          onSelected: (_) {
                            _updateSplitState(() {
                              _patchCard(
                                item.copyWith(
                                  width: DailyCareJournalCardStyle.widthFull,
                                ),
                              );
                            });
                          },
                        ),
                        ChoiceChip(
                          label: const Text('半寬'),
                          selected: item.isHalf,
                          onSelected: (_) {
                            _updateSplitState(() {
                              _patchCard(
                                item.copyWith(
                                  width: DailyCareJournalCardStyle.widthHalf,
                                ),
                              );
                            });
                          },
                        ),
                      ],
                    )
                  else
                    const Text(
                      '半寬固定',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  if (!pinned)
                    Row(
                      children: <Widget>[
                        const Text('排序', style: TextStyle(fontSize: 12)),
                        IconButton(
                          tooltip: '上移',
                          onPressed: index <= 2
                              ? null
                              : () => _moveCard(item.key, -1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: '下移',
                          onPressed: index == total - 1
                              ? null
                              : () => _moveCard(item.key, 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    '背景',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final String mode
                          in DailyCareJournalCardStyle.surfaceModes)
                        ChoiceChip(
                          label: Text(
                            DailyCareJournalCardStyle.surfaceLabel(mode),
                          ),
                          selected:
                              item.surfaceMode == mode ||
                              (mode ==
                                      DailyCareJournalCardStyle.surfaceFollow &&
                                  item.surfaceMode.trim().isEmpty &&
                                  item.followsSharedBackground),
                          onSelected: (_) {
                            _updateSplitState(() {
                              _patchCard(
                                item.copyWith(
                                  surfaceMode: mode,
                                  backgroundSource: DailyCareJournalCardStyle
                                      .backgroundFollow,
                                  backgroundAssetId:
                                      mode ==
                                          DailyCareJournalCardStyle
                                              .surfaceLibrary
                                      ? item.backgroundAssetId
                                      : '',
                                ),
                              );
                            });
                            if (mode ==
                                DailyCareJournalCardStyle.surfaceLibrary) {
                              _pickCardAssetFor(item);
                            }
                          },
                        ),
                    ],
                  ),
                  if (item.surfaceMode ==
                      DailyCareJournalCardStyle.surfaceLibrary)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton.icon(
                        onPressed: () => _pickCardAssetFor(item),
                        icon: const Icon(Icons.collections_outlined),
                        label: Text(
                          item.backgroundAssetId.isEmpty
                              ? '選擇圖庫圖片'
                              : '已選圖庫（${item.backgroundAssetId}）',
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    '文字顏色',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final String mode
                          in DailyCareJournalCardStyle.inkModes)
                        ChoiceChip(
                          label: Text(DailyCareJournalCardStyle.inkLabel(mode)),
                          selected: item.inkMode == mode,
                          onSelected: (_) {
                            _updateSplitState(() {
                              _patchCard(item.copyWith(inkMode: mode));
                            });
                          },
                        ),
                    ],
                  ),
                  if (item.inkMode == DailyCareJournalCardStyle.inkCustom)
                    _cardInkColorRow(item),
                  const SizedBox(height: 8),
                  const Text(
                    '標題小圖示',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _cardTitleIconEditor(item),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardInkColorRow(DailyCareJournalCardLayout item) {
    final int argb = item.inkColorArgb == 0
        ? DailyCareInk.dark.toARGB32()
        : item.inkColorArgb;
    const List<int> swatches = <int>[
      0xFF3A332C,
      0xFF2F5D50,
      0xFF3D6F9F,
      0xFFC47A4A,
      0xFFF6F0E6,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          for (final int color in swatches)
            InkWell(
              onTap: () {
                _updateSplitState(() {
                  _patchCard(item.copyWith(inkColorArgb: color));
                });
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Color(color),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: argb == color ? Colors.black87 : Colors.black26,
                    width: argb == color ? 2 : 1,
                  ),
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              final int? next = await showStoreBannerColorPicker(
                context,
                initial: Color(argb),
              );
              if (next == null || !mounted) {
                return;
              }
              _updateSplitState(() {
                _patchCard(item.copyWith(inkColorArgb: next));
              });
            },
            icon: const Icon(Icons.palette_outlined, size: 18),
            label: const Text('色盤'),
          ),
          SizedBox(
            width: 108,
            child: TextFormField(
              key: ValueKey<int>(argb),
              initialValue:
                  '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
              decoration: const InputDecoration(
                isDense: true,
                labelText: '#RRGGBB',
                border: OutlineInputBorder(),
              ),
              onFieldSubmitted: (String raw) {
                final int? parsed = _parseRgbHex(raw);
                if (parsed == null) {
                  return;
                }
                _updateSplitState(() {
                  _patchCard(item.copyWith(inkColorArgb: parsed));
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  int? _parseRgbHex(String raw) {
    final String hex = raw.trim().replaceFirst('#', '');
    if (hex.length != 6) {
      return null;
    }
    final int? rgb = int.tryParse(hex, radix: 16);
    if (rgb == null) {
      return null;
    }
    return 0xFF000000 | rgb;
  }

  void _moveCard(String key, int delta) {
    final List<DailyCareJournalCardLayout> rows =
        DailyCareJournalCardLayout.sorted(_journalCards);
    final int index = rows.indexWhere(
      (DailyCareJournalCardLayout row) => row.key == key,
    );
    final int next = index + delta;
    if (index < 0 || next < 0 || next >= rows.length) {
      return;
    }
    final DailyCareJournalCardLayout a = rows[index];
    final DailyCareJournalCardLayout b = rows[next];
    if (a.isPinned || b.isPinned) {
      return;
    }
    _updateSplitState(() {
      final Map<String, DailyCareJournalCardLayout> nextMap =
          Map<String, DailyCareJournalCardLayout>.from(_journalCards);
      nextMap[a.key] = a.copyWith(order: b.order);
      nextMap[b.key] = b.copyWith(order: a.order);
      _journalCards = nextMap;
    });
  }
}
