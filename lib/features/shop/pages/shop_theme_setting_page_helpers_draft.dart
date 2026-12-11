part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageDraft on _ShopThemeSettingPageState {
  void _bindModernDraftListeners() {
    for (final TextEditingController controller in <TextEditingController>[
      _modernHeaderSubtitleController,
      _modernBannerTitleController,
      _modernBannerSubtitleController,
      _modernBannerButtonTextController,
      _featuredStoreTitleController,
      _storeBannerTitleController,
      _storeBannerSubtitleController,
      _storeBannerButtonTextController,
    ]) {
      controller.addListener(_onModernDraftChanged);
    }
  }

  void _onModernDraftChanged() {
    if (!mounted || _isLoading || _selectedLayout != 'modern') {
      return;
    }
    _appearanceDirty = true;
    _updateSplitState(() {});
  }

  void _storeSelectedLayoutSettings() {
    _layoutSettings[_selectedLayout] = {
      'theme': _selectedTheme,
      'background': _selectedBackground,
      'cardStyle': _selectedCardStyle,
      'iconStyle': _selectedIconStyle,
      'density': _selectedDensity,
    };
  }

  void _applySelectedLayoutSettings() {
    final settings = _layoutSettings[_selectedLayout];

    if (settings == null) return;

    _selectedTheme = settings['theme'] ?? 'warmOrange';
    _selectedBackground = settings['background'] ?? 'warmWhite';
    _selectedCardStyle = settings['cardStyle'] ?? 'standard';
    _selectedIconStyle = settings['iconStyle'] ?? 'circle';
    _selectedDensity = settings['density'] ?? 'comfortable';
  }

  void _changeLayout(String layout) {
    if (layout == _selectedLayout) return;

    _updateSplitState(() {
      _storeSelectedLayoutSettings();
      _selectedLayout = layout;
      _applySelectedLayoutSettings();
    });
  }

  FrontendNavShopState get _navShopState {
    return FrontendNavShopState.fromShop(
      _loadedShop,
      showMemberCenter: _modernTheme.drawerSetting.showMemberCenter,
      showShopMenus: _modernTheme.drawerSetting.showShopMenus,
      loggedIn: true,
    );
  }

  void _replaceModernTheme(HomeThemeModel value) {
    _updateSplitState(() {
      _modernTheme = value;
      _appearanceDirty = true;
    });
  }

  HomeAppearanceDraft get _appearanceDraft {
    return HomeAppearanceDraft(
      storeHome: _draftStoreHomeSetting,
      theme: _modernTheme,
      desktopLayout: _desktopLayout,
      shopInfo: _shopInfo,
      sectionVisibility: _sectionVisibility.values,
      sectionOrder: _homeSectionOrder,
      rooms: _roomSection,
      environment: _environmentSection,
      about: _aboutSection,
      news: _newsSection,
      quickBooking: _quickBookingSection,
      information: _informationSections,
      navigation: _navigationConfig,
      bannerFrame: _modernBannerFrame,
      sharedEntry: _sharedEntryForDraft,
      displayStyle: _displayStyle,
      brandStyle: _brandStyle,
      quickActions: _quickActions,
      bannerButtonColorValue: _modernBannerButtonColorValue,
      bannerButtonTextColorValue: _modernBannerButtonTextColorValue,
      showStayServiceStrip: _showStayServiceStrip,
      featuredProductLayout: _featuredProductLayout,
      storeEntryLayout: _storeEntryLayout,
    );
  }

  bool get _chatReady {
    return _chatProvisioned ||
        _floatingButtonType == ShopChatService.floatingTypePetnestChat;
  }

  Map<String, dynamic> get _draftFloatingContact {
    return <String, dynamic>{
      'enabled': _floatingButtonEnabled,
      'type': _floatingButtonType,
      'size': _floatingButtonSize,
      'label': _floatingButtonLabelController.text.trim(),
    };
  }

  HomeShortcutGate _shortcutGate() {
    return HomeShortcutGate.fromShop(
      _loadedShop,
      memberCenterEnabled: _modernTheme.drawerSetting.showMemberCenter,
      showShopMenus: _modernTheme.drawerSetting.showShopMenus,
      floatingEnabled: _floatingButtonEnabled,
      floatingType: _floatingButtonType,
      chatProvisioned: _chatReady,
    );
  }

  Map<String, dynamic> get _previewModernAppearance =>
      _appearanceForPreset(homeAppearancePresetById(_browsingPresetId));

  Map<String, dynamic> _appearanceForPreset(HomeAppearancePreset? browsing) {
    if (browsing == null) {
      return _draftModernAppearance;
    }
    return _appearanceForDraft(browsing.apply(_appearanceDraft));
  }

  Map<String, dynamic> _appearanceForDraft(HomeAppearanceDraft next) {
    return <String, dynamic>{
      ..._draftModernAppearance,
      ...next.storeHome.toMap(),
      'themeColors': next.theme.toMap(),
      HomeDesktopLayoutSetting.mapKey: next.desktopLayout.toMap(),
      HomeShopInfoSetting.mapKey: next.shopInfo.toMap(),
      HomeSectionVisibility.mapKey: next.sectionVisibility,
      'homeSectionOrder': next.sectionOrder,
      'roomSection': next.rooms.toMap(),
      'environmentSection': next.environment.toMap(),
      'aboutSection': next.about.toMap(),
      'newsSection': next.news.toMap(),
      'quickBookingSection': next.quickBooking.toMap(),
      'informationSections': next.information.toMap(),
      HomeSharedEntrySectionSetting.mapKey: next.sharedEntry.toMap(),
      HomeDisplayStyleSetting.mapKey: next.displayStyle.saved
          ? next.displayStyle.toMap()
          : <String, dynamic>{},
      ...next.brandStyle.toMap(),
      HomeQuickActionSetting.mapKey: next.quickActions.toMap(),
      'bannerButtonColor': next.bannerButtonColorValue,
      'bannerButtonTextColor': next.bannerButtonTextColorValue,
      'showStayServiceStrip': next.showStayServiceStrip,
      'featuredProductLayout': next.featuredProductLayout,
      'storeEntryLayout': next.storeEntryLayout,
      ...next.bannerFrame.toMap(),
      ...next.navigation.toMap(),
    };
  }

  void _applyAppearancePreset(HomeAppearancePreset preset) {
    if (_isSaving) return;
    _pendingSuiteId = preset.id;
    _applyStyleDraft(preset, preset.apply(_appearanceDraft));
  }

  void _applyStyleDraft(HomeAppearancePreset preset, HomeAppearanceDraft next) {
    _updateSplitState(() {
      if (_selectedLayout != 'modern') {
        _storeSelectedLayoutSettings();
        _selectedLayout = 'modern';
        _applySelectedLayoutSettings();
      }
      _setStoreHomeDraft(next.storeHome);
      _modernTheme = next.theme;
      _desktopLayout = next.desktopLayout;
      _shopInfo = next.shopInfo;
      _sectionVisibility = HomeSectionVisibility(next.sectionVisibility);
      _homeSectionOrder = next.sectionOrder;
      _roomSection = next.rooms;
      _environmentSection = next.environment;
      _aboutSection = next.about;
      _newsSection = next.news;
      _quickBookingSection = next.quickBooking;
      _informationSections = next.information;
      _navigationConfig = next.navigation;
      _modernBannerFrame = next.bannerFrame;
      _sharedEntrySection = next.sharedEntry;
      _displayStyle = next.displayStyle;
      _brandStyle = next.brandStyle;
      _quickActions = next.quickActions;
      _modernBannerButtonColorValue = next.bannerButtonColorValue;
      _modernBannerButtonTextColorValue = next.bannerButtonTextColorValue;
      _showStayServiceStrip = next.showStayServiceStrip;
      _featuredProductLayout = next.featuredProductLayout;
      _storeEntryLayout = next.storeEntryLayout;
      _appearancePresetId = preset.id;
      _browsingPresetId = null;
      _appearanceDirty = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已套用『${preset.name}』預覽，確認後請儲存外觀設定。')),
    );
  }
}
