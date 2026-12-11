part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPagePresets on _ShopThemeSettingPageState {
  Future<void> _openPresetSettings(HomeAppearancePreset preset) async {
    if (_isSaving) return;
    if (_appearancePresetId != null) {
      _styleDrafts[_appearancePresetId!] = _appearanceDraft;
    }
    final initial = _styleDrafts[preset.id] ?? preset.apply(_appearanceDraft);
    final result = await Navigator.of(context).push<HomePresetSettingsResult>(
      MaterialPageRoute(
        builder: (context) => HomePresetSettingsPage(
          preset: preset,
          initialDraft: initial,
          navigationState: _navShopState,
          previewBuilder: (draft) => ModernHomeEditorPreview(
            shopId: widget.shopId,
            draftModernAppearance: _appearanceForDraft(draft),
            draftLogoUrl: _modernLogoUrl,
            draftFloatingContact: _draftFloatingContact,
            draftStoreChatEnabled: _chatReady,
            showCaption: false,
            showPhoneChrome: true,
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (preset.id != _appearancePresetId) _pendingSuiteId = preset.id;
    _styleDrafts[preset.id] = result.draft;
    _applyStyleDraft(preset, result.draft);
    if (result.openSection != null) {
      if (result.openSection == 'brand') {
        _selectAppearanceCategory(AppearanceCategories.brand);
      } else {
        _selectHomeSection(result.openSection!);
      }
    }
  }

  Widget _appearancePresetStrip() {
    return StreamBuilder<bool>(
      key: ValueKey(_pageStyleMatch),
      stream: _pendingSuiteId == null ? _pageStyleMatch : null,
      builder: (context, pageMatch) => HomeAppearancePresetStrip(
        pagesMatch: _pendingSuiteId != null ? true : pageMatch.data,
        pageStatusUnavailable: _pendingSuiteId == null && pageMatch.hasError,
        showHeading: false,
        devicePreviewBuilder: (preset, desktop, enlarged) => LayoutBuilder(
          builder: (context, constraints) {
            final width = desktop ? 1280.0 : 390.0;
            final height = enlarged
                ? (desktop ? 900.0 : 844.0)
                : (desktop ? 1600.0 : 1700.0);
            return FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                height: height,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(width, height),
                    padding: EdgeInsets.zero,
                    viewPadding: EdgeInsets.zero,
                    viewInsets: EdgeInsets.zero,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: ModernHomeEditorPreview(
                    shopId: widget.shopId,
                    draftModernAppearance: _appearanceForPreset(preset),
                    draftLogoUrl: _modernLogoUrl,
                    draftFloatingContact: _draftFloatingContact,
                    draftStoreChatEnabled: _chatReady,
                    showCaption: false,
                    showPhoneChrome: false,
                    frameWidth: width,
                  ),
                ),
              ),
            );
          },
        ),
        draft: _appearanceDraft,
        presetId: _appearancePresetId,
        previewingId: _browsingPresetId,
        accent: _modernTheme.primaryColor,
        onPreview: (HomeAppearancePreset preset) {
          _updateSplitState(() => _browsingPresetId = preset.id);
        },
        onRestore: () {
          _updateSplitState(() => _browsingPresetId = null);
        },
        onApply: _applyAppearancePreset,
        onOpenSettings: _openPresetSettings,
      ),
    );
  }

  Widget _headingAccentColorSetting(String sectionId) {
    final custom = _modernTheme.headingAccentColors[sectionId];
    final useShopInfoPalette =
        sectionId == 'shopInfo' && !_shopInfo.followTheme;
    final defaultLabel = useShopInfoPalette ? '跟隨店家資訊配色' : '跟隨主題色';
    final color = custom == null && useShopInfoPalette
        ? Color(
            shopInfoPresets
                .firstWhere(
                  (preset) => preset.id == _shopInfo.preset,
                  orElse: () => shopInfoPresets.first,
                )
                .accent,
          )
        : _modernTheme.headingAccentColor(sectionId);
    void update(int? value) {
      final colors = Map<String, int>.of(_modernTheme.headingAccentColors);
      if (value == null) {
        colors.remove(sectionId);
      } else {
        colors[sectionId] = value;
      }
      _updateSplitState(() {
        _modernTheme = _modernTheme.copyWith(headingAccentColors: colors);
        _appearanceDirty = true;
      });
    }

    return ListTile(
      dense: true,
      leading: Icon(Icons.circle, color: color, size: 18),
      title: const Text('標題左側豎線顏色'),
      subtitle: Text(custom == null ? defaultLabel : '使用自訂色'),
      onTap: _isSaving
          ? null
          : () async {
              final value = await showHomeColorPicker(context, initial: color);
              if (mounted && value != null && !_isSaving) update(value);
            },
      trailing: custom == null
          ? null
          : TextButton(
              onPressed: _isSaving ? null : () => update(null),
              child: Text(defaultLabel),
            ),
    );
  }

  Widget _withHeadingAccentColor(String sectionId, Widget settings) => Column(
    children: [
      _headingAccentColorSetting(sectionId),
      Expanded(child: settings),
    ],
  );
}
