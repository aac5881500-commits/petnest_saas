part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageAppearanceEditor on _ShopThemeSettingPageState {
  List<Widget> _storeEntryCategory() => [
    KeyedSubtree(
      key: _storeSettingsKey,
      child: _editorCard(
        title: '首頁商城入口',
        subtitle: '入口卡片在這裡設定；商城內部頁面、商品與接單狀態仍在商城管理。',
        child: StoreFrontHomeSettingsSection(
          key: _storeEntryEditorKey,
          shopId: widget.shopId,
          canManage: !_isSaving,
          entryOnly: true,
          compatiblePlacements: homeStorePlacementOptions(
            rooms: _roomSection,
            environment: _environmentSection,
            about: _aboutSection,
            news: _newsSection,
            information: _informationSections,
            quickBooking: _quickBookingSection,
          ),
          fallbackImageUrl:
              ((_loadedShop['coverUrl'] ?? '').toString().trim().isNotEmpty
                      ? _loadedShop['coverUrl']
                      : _loadedShop['logoUrl'] ?? '')
                  .toString(),
          initialSetting: _draftStoreHomeSetting,
          theme: _modernTheme,
          onBusyChanged: (busy) {
            if (mounted)
              _updateSplitState(() => _isUploadingSectionPhoto = busy);
          },
          onChanged: (value) {
            _updateSplitState(() {
              if (_storeEntryPlacement != value.storeEntryPlacement) {
                _storePreviewSectionId =
                    HomeStorePlacement.section(value.storeEntryPlacement) ??
                    'storeEntrance';
                _storePreviewFocusToken++;
              }
              _setStoreHomeDraft(
                value.copyWith(
                  showFeaturedProducts: _showFeaturedStoreProducts,
                  featuredTitle: _featuredStoreTitleController.text.trim(),
                  featuredProductLayout: _featuredProductLayout,
                ),
              );
              _appearanceDirty = true;
            });
          },
        ),
      ),
    ),
    ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('進階調整'),
      subtitle: const Text('精選商品排列與區塊標題配色'),
      children: [
        _editorCard(
          title: '首頁精選商品排列',
          subtitle: '只調整首頁商品卡；商品照片、價格及上下架沿用商城管理。',
          child: DropdownButtonFormField<String>(
            key: ValueKey('featured-layout-$_featuredProductLayout'),
            initialValue: _featuredProductLayout,
            isExpanded: true,
            items: [
              for (final layout in ModernFeaturedProductLayouts.all)
                DropdownMenuItem(
                  value: layout,
                  child: Text(ModernFeaturedProductLayouts.label(layout)),
                ),
            ],
            onChanged: (value) {
              if (value != null)
                _updateSplitState(() {
                  _featuredProductLayout = value;
                  _appearanceDirty = true;
                });
            },
          ),
        ),
        _headingAccentColorSetting('storeEntrance'),
      ],
    ),
  ];

  List<Widget> _brandCategory() {
    return <Widget>[
      KeyedSubtree(
        key: _headerSettingsKey,
        child: StoreBrandSettingsCard(
          style: _brandStyle,
          theme: _modernTheme,
          shopName: (_loadedShop['name'] ?? '').toString(),
          subtitleController: _modernHeaderSubtitleController,
          logoSection: _buildModernLogoSettings(),
          hasLogo:
              _modernLogoUrl.trim().isNotEmpty ||
              _modernLogoPreviewBytes != null,
          onChanged: (StoreBrandStyle style) {
            _updateSplitState(() {
              _brandStyle = style;
              _appearanceDirty = true;
            });
          },
        ),
      ),
    ];
  }

  List<Widget> _sharedCardCategory() {
    return <Widget>[
      KeyedSubtree(
        key: _sharedEntrySettingsKey,
        child: _editorCard(
          title: '首頁共用精緻小卡區',
          subtitle: '選擇要放上首頁的功能入口。外觀在這裡統一調整，每張小卡只編輯圖片、文字與顏色。',
          summary: _sharedEntrySection.enabled ? '已啟用' : '未啟用',
          child: SharedEntrySettingsCard(
            setting: _sharedEntryForDraft,
            cards: <SharedEntryCardRef>[
              for (final String id in sharedEntryJoinedIds(
                section: _sharedEntryForDraft,
                rooms: _roomSection,
              ))
                SharedEntryCardRef(id: id, label: sharedEntryCardLabel(id)),
            ],
            onChanged: _applySharedSection,
          ),
        ),
      ),
    ];
  }

  List<Widget> _bannerCategory() {
    return <Widget>[
      KeyedSubtree(
        key: _bannerSettingsKey,
        child: _editorCard(
          title: '首頁活動海報',
          subtitle: '同一個海報區域可切換經典完整海報或活動滑動海報。圖片與連結仍到活動海報管理編輯。',
          summary: _bannerStatusText,
          child: _buildHomeBannerDisplaySettings(),
        ),
      ),
    ];
  }

  void _setDesktopLayout(String preset) => _updateSplitState(() {
    _desktopLayout = HomeDesktopLayoutSetting(preset: preset);
    _appearanceDirty = true;
  });

  Widget _desktopLayoutCard() => _editorCard(
    title: '電腦版排版快選',
    subtitle: '與手機共用照片、文字與房型，只調整寬螢幕排版。',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in HomeDesktopLayoutSetting.labels.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: _desktopLayout.preset == entry.key,
                onSelected: (_) => _setDesktopLayout(entry.key),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(HomeDesktopLayoutSetting.descriptions[_desktopLayout.preset]!),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _openDesktopLayoutPreview,
          icon: const Icon(Icons.desktop_windows_outlined),
          label: const Text('預覽電腦版'),
        ),
      ],
    ),
  );

  void _openDesktopLayoutPreview() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: StatefulBuilder(
          builder: (context, redraw) => Scaffold(
            appBar: AppBar(
              leading: const CloseButton(),
              title: const Text('電腦版排版預覽'),
              actions: [
                TextButton(
                  onPressed: () async {
                    await _saveSettings();
                    if (context.mounted) redraw(() {});
                  },
                  child: const Text('儲存排版'),
                ),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final entry
                          in HomeDesktopLayoutSetting.labels.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: _desktopLayout.preset == entry.key,
                          onSelected: (_) {
                            _setDesktopLayout(entry.key);
                            redraw(() {});
                          },
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ModernHomeEditorPreview(
                    key: ValueKey('desktop-preview-${_desktopLayout.preset}'),
                    shopId: widget.shopId,
                    draftModernAppearance: _previewModernAppearance,
                    draftLogoUrl: _modernLogoUrl,
                    draftFloatingContact: _draftFloatingContact,
                    draftStoreChatEnabled: _chatReady,
                    showCaption: false,
                    showPhoneChrome: false,
                    frameWidth: 1600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _presetCategory() => [_appearancePresetStrip()];

  List<Widget> _backgroundCategory() {
    return <Widget>[
      HomeColorSettingsPanel(
        theme: _modernTheme,
        entryTheme: _colorEntryTheme,
        onChanged: _replaceModernTheme,
      ),
    ];
  }

  List<Widget> _otherAppearanceCategory() {
    return <Widget>[
      _roleActionCards(),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('進階調整'),
        subtitle: const Text('電腦版排版、經典版與原有服務入口'),
        children: [
          _desktopLayoutCard(),
          _editorCard(
            title: '新版首頁基本外觀',
            subtitle: '目前使用新版首頁',
            trailing: TextButton(
              onPressed: () => _changeLayout('classic'),
              child: const Text('改用經典版'),
            ),
            child: const Text(
              '顧客進入店家時會看到新版 Beta。經典版的顏色設定會保留。',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          SwitchListTile(
            title: const Text('顯示原有服務入口列'),
            subtitle: const Text('與獨立環境、關於我們展示分開控制。'),
            value: _showStayServiceStrip,
            onChanged: (v) => _updateSplitState(() {
              _showStayServiceStrip = v;
              _appearanceDirty = true;
            }),
          ),
        ],
      ),
      if (_pendingSectionSelected)
        KeyedSubtree(
          key: _pendingSettingsKey,
          child: _editorCard(
            title: _pendingSectionLabel(_selectedHomeSection),
            subtitle: '此區塊設定後續開放',
            child: const Text(
              '此區塊設定後續開放',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
        ),
    ];
  }
}
