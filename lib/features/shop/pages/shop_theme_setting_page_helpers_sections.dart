part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageSections on _ShopThemeSettingPageState {
  void _applySharedSection(HomeSharedEntrySectionSetting value) {
    _updateSplitState(() {
      _sharedEntrySection = value;
      _appearanceDirty = true;
    });
  }

  Widget _sectionDisplaySwitch(String sourceId) =>
      sourceId == HomeSharedEntrySources.reviews
      ? const ListTile(
          title: Text('顧客評價固定公開'),
          subtitle: Text('不想顯示大區塊時，請選擇迷你評分入口。'),
        )
      : SwitchListTile(
          title: Text('在首頁顯示${HomeSharedEntrySources.label(sourceId)}展示'),
          subtitle: const Text('只控制首頁的獨立展示，不影響首頁小卡及功能內頁。'),
          value: _sectionVisibility.shows(sourceId),
          onChanged: (value) => _updateSplitState(() {
            _sectionVisibility = _sectionVisibility.withValue(sourceId, value);
            switch (sourceId) {
              case HomeSharedEntrySources.policy:
                _informationSections = _informationSections.copyWith(
                  policy: _informationSections.policy.copyWith(
                    showOnHome: value,
                  ),
                );
              case HomeSharedEntrySources.faq:
                _informationSections = _informationSections.copyWith(
                  faq: _informationSections.faq.copyWith(showOnHome: value),
                );
              case HomeSharedEntrySources.reviews:
                _informationSections = _informationSections.copyWith(
                  reviews: _informationSections.reviews.copyWith(
                    showOnHome: value,
                  ),
                );
              case HomeSharedEntrySources.quickBooking:
                _quickBookingSection = _quickBookingSection.copyWith(
                  showOnHome: value,
                );
              case HomeSharedEntrySources.about:
                _aboutSection = _aboutSection.copyWith(enabled: value);
            }

            _appearanceDirty = true;
          }),
        );

  Widget _withSectionDisplay(String sourceId, Widget settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _sectionDisplaySwitch(sourceId),
        Expanded(child: settings),
      ],
    );
  }

  HomeSharedEntrySectionSetting get _sharedEntryForDraft {
    return _sharedEntrySection;
  }

  Map<String, dynamic> get _draftModernAppearance {
    return <String, dynamic>{
      ...Map<String, String>.from(_layoutSettings['modern']!),
      'headerSubtitle': StoreBrandTextPolicy.sanitizeSubtitle(
        _modernHeaderSubtitleController.text,
      ),
      'bannerTitle': _modernBannerTitleController.text.trim(),
      'bannerSubtitle': _modernBannerSubtitleController.text.trim(),
      'bannerTitleStyle': _modernBannerTitleStyle.toMap(),
      'bannerSubtitleStyle': _modernBannerSubtitleStyle.toMap(),
      'bannerButtonText': _modernBannerButtonTextController.text.trim(),
      'bannerButtonColor': _modernBannerButtonColorValue,
      'bannerButtonTextColor': _modernBannerButtonTextColorValue,
      ..._modernBannerFrame.toMap(),
      'themeColors': _modernTheme.toMap(),
      ..._brandStyle.toMap(),
      'homeSectionOrder': _homeSectionOrder,
      HomeSectionVisibility.mapKey: _sectionVisibility.toMap(),
      'roomSection': _roomSection.toMap(),
      HomeSharedEntrySectionSetting.mapKey: _sharedEntryForDraft.toMap(),
      if (_displayStyle.saved)
        HomeDisplayStyleSetting.mapKey: _displayStyle.toMap(),
      'environmentSection': _environmentSection.toMap(),
      'aboutSection': _aboutSection.toMap(),
      HomeDesktopLayoutSetting.mapKey: _desktopLayout.toMap(),
      HomeShopInfoSetting.mapKey: _shopInfo.toMap(),
      'newsSection': _newsSection.toMap(),
      'quickBookingSection': _quickBookingSection.toMap(),
      'informationSections': _informationSections.toMap(),
      homeAppearancePresetIdKey: ?_appearancePresetId,
      'showStayServiceStrip': _showStayServiceStrip,
      HomeQuickActionSetting.mapKey: _quickActions.toMap(),
      ..._draftStoreHomeSetting.toMap(),
      ..._navigationConfig.toMap(),
    };
  }

  String get _bannerStatusText {
    final String mode = _modernBannerFrame.isActivity ? '活動滑動海報' : '經典完整海報';
    return '已啟用・$_enabledHomeBannerCount 張海報・$mode';
  }

  ModernStoreHomeSetting get _draftStoreHomeSetting {
    final String imageUrl = _committedStoreCardImageUrl;
    final String imagePath = _committedStoreCardImagePath;
    return ModernStoreHomeSetting(
      showFeaturedProducts: _showFeaturedStoreProducts,
      featuredTitle: _featuredStoreTitleController.text.trim(),
      featuredProductLayout: _featuredProductLayout,
      showStoreBanner: _showStoreBanner,
      storeBannerTitle: _storeBannerTitleController.text.trim(),
      storeBannerSubtitle: _storeBannerSubtitleController.text.trim(),
      storeBannerButtonText: _storeBannerButtonTextController.text.trim(),
      storeBannerImageUrl: imageUrl,
      storeBannerImageStoragePath: imagePath,
      storeBannerBackgroundFit: _storeCardBackgroundFit,
      storeBannerBackgroundAlignment: _storeCardBackgroundAlignment,
      storeBannerOverlayPreset: _storeCardOverlayPreset,
      storeBannerOverlayTone: _storeCardOverlayTone,
      storeBannerTitleColorPreset: _storeCardTitleColorPreset,
      storeBannerSubtitleColorPreset: _storeCardSubtitleColorPreset,
      storeBannerButtonColorPreset: _storeCardButtonColorPreset,
      storeBannerContentPosition: _storeCardContentPosition,
      storeEntryLayout: _storeEntryLayout,
      storeEntryPlacement: _storeEntryPlacement,
      storeSectionTitle: _storeSectionTitle,
      storeHeadingAccent: _storeHeadingAccent,
      storeEntrySecondImageUrl: _storeEntrySecondImageUrl,
      storeEntrySecondImageStoragePath: _storeEntrySecondImagePath,
    );
  }

  void _adoptStoreHome(ModernStoreHomeSetting setting) {
    _loadedStoreHomeSetting = setting;
    _setStoreHomeDraft(setting);
  }

  void _setStoreHomeDraft(ModernStoreHomeSetting setting) {
    _showFeaturedStoreProducts = setting.showFeaturedProducts;
    _featuredStoreTitleController.text = setting.featuredTitle;
    _showStoreBanner = setting.showStoreBanner;

    _storeBannerTitleController.text = setting.storeBannerTitle;
    _storeBannerSubtitleController.text = setting.storeBannerSubtitle;
    _storeBannerButtonTextController.text = setting.storeBannerButtonText;
    _storeCardBackgroundFit = setting.storeBannerBackgroundFit;
    _storeCardBackgroundAlignment = setting.storeBannerBackgroundAlignment;
    _storeCardOverlayPreset = setting.storeBannerOverlayPreset;
    _storeCardOverlayTone = setting.storeBannerOverlayTone;
    _storeCardTitleColorPreset = setting.storeBannerTitleColorPreset;
    _storeCardSubtitleColorPreset = setting.storeBannerSubtitleColorPreset;
    _storeCardButtonColorPreset = setting.storeBannerButtonColorPreset;
    _storeCardContentPosition = setting.storeBannerContentPosition;
    _featuredProductLayout = setting.featuredProductLayout;
    _storeEntryLayout = setting.storeEntryLayout;
    _storeEntryPlacement = setting.storeEntryPlacement;
    _storeSectionTitle = setting.storeSectionTitle;
    _storeHeadingAccent = setting.storeHeadingAccent;

    _committedStoreCardImageUrl = setting.storeBannerImageUrl;
    _committedStoreCardImagePath = setting.storeBannerImageStoragePath;
    _storeEntrySecondImageUrl = setting.storeEntrySecondImageUrl;
    _storeEntrySecondImagePath = setting.storeEntrySecondImageStoragePath;
  }

  Future<ModernStoreHomeSetting> _storeHomeSettingForSave() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('shops')
        .doc(widget.shopId)
        .get();
    final Object? rawAppearance = snapshot.data()?['homeAppearance'];
    final Map<String, dynamic> appearance = rawAppearance is Map
        ? Map<String, dynamic>.from(rawAppearance)
        : <String, dynamic>{};
    final Object? rawModern = appearance['modern'];
    final Map<String, dynamic> modern = rawModern is Map
        ? Map<String, dynamic>.from(rawModern)
        : <String, dynamic>{};
    final ModernStoreHomeSetting latest = ModernStoreHomeSetting.fromMap(
      modern,
    );
    return mergeStoreHomeDisplayDraft(
      latest: latest,
      loaded: _loadedStoreHomeSetting,
      draft: _draftStoreHomeSetting,
    );
  }

  String get _newsAvailabilityText =>
      _newsAvailability?.message(_newsSection.source) ?? '正在載入可展示消息…';

  Future<void> _openAppearanceContent(
    String permission,
    WidgetBuilder page, {
    bool policy = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final member = await ShopService.instance.getUserMemberInShop(
        shopId: widget.shopId,
        uid: user.uid,
      );
      final shop =
          (await FirebaseFirestore.instance
                  .collection('shops')
                  .doc(widget.shopId)
                  .get())
              .data();
      if (!mounted) return;
      if (shop == null ||
          !isPhoneSetupCompleted(shop) ||
          !isAddressSetupCompleted(shop) ||
          !ShopPermissionService.canEditShopData(shop) ||
          !ShopMemberPermissionService.instance.hasPermission(
            member,
            permission,
          ) ||
          (policy && !ShopPlanService.canUsePolicySettings(shop))) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('目前權限或方案無法開啟此內容管理。')));
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('暫時無法確認內容管理權限，請稍後再試。')));
      }
    }
  }

  Widget _buildRoomPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const <Widget>[
          Text('房型展示只套用在新版前台。請先在外觀設定改用新版首頁。', style: TextStyle(height: 1.4)),
        ],
      );
    }
    final Widget settings = RoomSectionSettingsPanel(
      shopId: widget.shopId,
      setting: _roomSection,
      theme: _modernTheme,
      selectedRoomTypeId: _selectedRoomTypeId,
      sharedZoneEnabled: _sharedEntrySection.enabled,
      hideSharedPlacement: true,
      onChanged: (HomeRoomSectionSetting value) {
        _updateSplitState(() {
          _roomSection = value;
          _appearanceDirty = true;
        });
      },
      onManageRooms: _openRoomManagement,
    );
    final Widget roomSettings = _withSectionDisplay(
      HomeSharedEntrySources.rooms,
      _withHeadingAccentColor('rooms', settings),
    );
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 452,
              child: _homeCanvasPreview(
                showCaption: true,
                canvasMode: 'roomDesktop',
                focusSectionId: 'rooms',
                focusSectionToken: _roomFocusToken,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: roomSettings),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openRoomSectionPreview,
              icon: const Icon(Icons.smartphone_outlined),
              label: const Text('預覽房型區塊'),
            ),
          ),
        ),
        Expanded(child: roomSettings),
      ],
    );
  }

  Future<void> _openEnvironmentManagement() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShopEnvironmentManagePage(shopId: widget.shopId),
      ),
    );
    if (!mounted) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get();
      if (mounted) {
        _updateSplitState(
          () => _loadedShop = {
            ..._loadedShop,
            'environmentIntro': doc.data()?['environmentIntro'],
          },
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('環境資料暫時無法更新，首頁外觀草稿仍保留。')));
      }
    }
  }

  Widget _buildEnvironmentPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const <Widget>[
          Text('環境展示只套用在新版前台。請先在外觀設定改用新版首頁。', style: TextStyle(height: 1.4)),
        ],
      );
    }
    final Widget settings = EnvironmentSectionSettingsPanel(
      setting: _environmentSection,
      theme: _modernTheme,
      visible: _sectionVisibility.shows(HomeSharedEntrySources.facilities),
      onVisibleChanged: (value) => _updateSplitState(() {
        _sectionVisibility = _sectionVisibility.withValue(
          HomeSharedEntrySources.facilities,
          value,
        );
        _appearanceDirty = true;
      }),
      environmentIntro: _loadedShop['environmentIntro'] is Map
          ? Map<String, dynamic>.from(_loadedShop['environmentIntro'] as Map)
          : const {},
      onManage: _openEnvironmentManagement,
      displayStyles: _displayStyle,
      onDisplayStyles: (value) => _updateSplitState(() {
        _displayStyle = value;
        _appearanceDirty = true;
      }),
      onChanged: (HomeEnvironmentSectionSetting value) {
        _updateSplitState(() {
          _environmentSection = value;
          _appearanceDirty = true;
        });
      },
    );
    final Widget environmentSettings = _withHeadingAccentColor(
      'facilities',
      settings,
    );
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 452,
              child: _homeCanvasPreview(
                showCaption: true,
                canvasMode: 'environmentDesktop',
                focusSectionId: 'facilities',
                focusSectionToken: _environmentFocusToken,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: environmentSettings),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openEnvironmentSectionPreview,
              icon: const Icon(Icons.smartphone_outlined),
              label: const Text('預覽環境區塊'),
            ),
          ),
        ),
        Expanded(child: environmentSettings),
      ],
    );
  }

  void _openEnvironmentSectionPreview() {
    _updateSplitState(() => _environmentFocusToken++);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('預覽環境區塊'),
              leading: const CloseButton(),
            ),
            body: _homeCanvasPreview(
              showCaption: false,
              canvasMode: 'environmentDialog',
              focusSectionId: 'facilities',
              focusSectionToken: _environmentFocusToken,
              embeddedAdminPreview: false,
            ),
          ),
        );
      },
    );
  }

  Widget _buildAboutPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const <Widget>[
          Text(
            '關於我們首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
            style: TextStyle(height: 1.4),
          ),
        ],
      );
    }
    final Map<String, dynamic> intro = _loadedShop['environmentIntro'] is Map
        ? Map<String, dynamic>.from(_loadedShop['environmentIntro'] as Map)
        : <String, dynamic>{};
    final Widget settings = AboutSectionSettingsPanel(
      setting: _aboutSection,
      visible:
          _sectionVisibility.shows(HomeSharedEntrySources.about) &&
          _aboutSection.enabled,
      onVisibilityChanged: (value) => _updateSplitState(() {
        _sectionVisibility = _sectionVisibility.withValue(
          HomeSharedEntrySources.about,
          value,
        );
        _aboutSection = _aboutSection.copyWith(enabled: value);
        _appearanceDirty = true;
      }),
      displayStyles: _displayStyle,
      onDisplayStyles: (value) => _updateSplitState(() {
        _displayStyle = value;
        _appearanceDirty = true;
      }),
      theme: _modernTheme,
      shop: _loadedShop,
      environmentIntro: intro,
      onManage: () => _openAppearanceContent(
        ShopPermissionKeys.manageFrontendContent,
        (_) => ShopAboutManagePage(shopId: widget.shopId),
      ),
      imageChoices: HomeAboutSectionSetting.imageChoices(
        shop: _loadedShop,
        environmentIntro: intro,
      ),
      onChanged: (HomeAboutSectionSetting value) {
        _updateSplitState(() {
          _aboutSection = value;
          _appearanceDirty = true;
        });
      },
    );
    final Widget aboutSettings = _withHeadingAccentColor('about', settings);
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 452,
              child: _homeCanvasPreview(
                showCaption: true,
                canvasMode: 'aboutDesktop',
                focusSectionId: 'about',
                focusSectionToken: _aboutFocusToken,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: aboutSettings),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openAboutSectionPreview,
              icon: const Icon(Icons.smartphone_outlined),
              label: const Text('預覽關於我們'),
            ),
          ),
        ),
        Expanded(child: aboutSettings),
      ],
    );
  }

  Widget _buildNewsPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const <Widget>[
          Text(
            '最新消息首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
            style: TextStyle(height: 1.4),
          ),
        ],
      );
    }
    final Widget settings = NewsSectionSettingsPanel(
      shopId: widget.shopId,
      onPlaceNearRooms: (before) => _updateSplitState(() {
        final order = List<String>.of(_homeSectionOrder)
          ..remove('announcements');
        final index = order.indexOf('rooms');
        order.insert(
          index < 0 ? order.length : index + (before ? 0 : 1),
          'announcements',
        );
        _homeSectionOrder = HomeSectionOrder.normalize(order);
        _appearanceDirty = true;
      }),
      onBusyChanged: (busy) {
        if (mounted) _updateSplitState(() => _isUploadingSectionPhoto = busy);
      },
      setting: _newsSection,
      displayStyles: _displayStyle,
      onDisplayStyles: (value) => _updateSplitState(() {
        _displayStyle = value;
        _appearanceDirty = true;
      }),
      availability: _newsAvailabilityText,
      theme: _modernTheme,
      locked: _loadedShop['showAnnouncementSection'] == false,
      onOpenFeatures: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ShopAnnouncementManagePage(shopId: widget.shopId),
          ),
        );
      },
      onChanged: (HomeNewsSectionSetting value) {
        _updateSplitState(() {
          _newsSection = value;
          _appearanceDirty = true;
        });
      },
    );
    final Widget newsSettings = _withSectionDisplay(
      HomeSharedEntrySources.announcements,
      _withHeadingAccentColor('announcements', settings),
    );
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 452,
              child: _homeCanvasPreview(
                showCaption: true,
                canvasMode: 'newsDesktop',
                focusSectionId: 'announcements',
                focusSectionToken: _newsFocusToken,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: newsSettings),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openNewsSectionPreview,
              icon: const Icon(Icons.smartphone_outlined),
              label: const Text('預覽最新消息'),
            ),
          ),
        ),
        Expanded(child: newsSettings),
      ],
    );
  }

  void _openNewsSectionPreview() {
    _updateSplitState(() => _newsFocusToken++);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('預覽最新消息'),
              leading: const CloseButton(),
            ),
            body: _homeCanvasPreview(
              showCaption: false,
              canvasMode: 'newsDialog',
              focusSectionId: 'announcements',
              focusSectionToken: _newsFocusToken,
              embeddedAdminPreview: false,
            ),
          ),
        );
      },
    );
  }

  void _openAboutSectionPreview() {
    _updateSplitState(() => _aboutFocusToken++);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('預覽關於我們'),
              leading: const CloseButton(),
            ),
            body: _homeCanvasPreview(
              showCaption: false,
              canvasMode: 'aboutDialog',
              focusSectionId: 'about',
              focusSectionToken: _aboutFocusToken,
              embeddedAdminPreview: false,
            ),
          ),
        );
      },
    );
  }

  void _openRoomManagement() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShopRoomTypePage(shopId: widget.shopId),
      ),
    );
  }

  void _openRoomSectionPreview() {
    _updateSplitState(() => _roomFocusToken++);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('預覽房型區塊'),
              leading: const CloseButton(),
            ),
            body: _homeCanvasPreview(
              showCaption: false,
              canvasMode: 'roomDialog',
              focusSectionId: 'rooms',
              focusSectionToken: _roomFocusToken,
              embeddedAdminPreview: false,
            ),
          ),
        );
      },
    );
  }

  bool get _accommodationAvailable => _loadedShop['bookingEnabled'] != false;

  bool get _daycareAvailable => DaycareSettingsService.instance
      .isEnabledForShop(shop: _loadedShop, settings: _daycareSettings);

  Widget _buildQuickBookingPane(bool desktopModern) {
    return _sectionEditorPane(
      desktopModern: desktopModern,
      classicMessage: '快速預約首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
      previewLabel: '預覽快速預約',
      focusSectionId: 'quickBooking',
      focusSectionToken: _quickBookingFocusToken,
      canvasMode: 'quickBooking',
      sharedSourceId: HomeSharedEntrySources.quickBooking,
      settings: QuickBookingSectionSettingsPanel(
        setting: _quickBookingSection,
        theme: _modernTheme,
        accommodationAvailable: _accommodationAvailable,
        daycareAvailable: _daycareAvailable,
        onChanged: (HomeQuickBookingSectionSetting value) {
          _updateSplitState(() {
            _quickBookingSection = value;
            _appearanceDirty = true;
          });
        },
      ),
    );
  }

  Widget _buildPolicyPane(bool desktopModern) {
    return _sectionEditorPane(
      desktopModern: desktopModern,
      classicMessage: '入住須知首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
      previewLabel: '預覽入住須知',
      focusSectionId: 'policy',
      focusSectionToken: _policyFocusToken,
      canvasMode: 'policy',
      sharedSourceId: HomeSharedEntrySources.policy,
      settings: PolicySectionSettingsPanel(
        setting: _informationSections,
        onManage: () => _openAppearanceContent(
          ShopPermissionKeys.managePolicy,
          (_) => ShopPolicyPage(shopId: widget.shopId),
          policy: true,
        ),
        theme: _modernTheme,
        onChanged: (HomeInformationSectionsSetting value) {
          _updateSplitState(() {
            if (_informationSections.policy.showOnHome !=
                value.policy.showOnHome) {
              _sectionVisibility = _sectionVisibility.withValue(
                'policy',
                value.policy.showOnHome,
              );
            }
            _informationSections = value;
            _appearanceDirty = true;
          });
        },
      ),
    );
  }

  Widget _buildFaqPane(bool desktopModern) {
    return _sectionEditorPane(
      desktopModern: desktopModern,
      classicMessage: '常見問題首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
      previewLabel: '預覽常見問題',
      focusSectionId: 'faq',
      focusSectionToken: _faqFocusToken,
      canvasMode: 'faq',
      sharedSourceId: HomeSharedEntrySources.faq,
      settings: _withHeadingAccentColor(
        'faq',
        FaqSectionSettingsPanel(
          setting: _informationSections,
          theme: _modernTheme,
          locked: _loadedShop['showFaqSection'] == false,
          onOpenFeatures: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ShopFaqManagePage(shopId: widget.shopId),
              ),
            );
          },
          onChanged: (HomeInformationSectionsSetting value) {
            _updateSplitState(() {
              if (_informationSections.faq.showOnHome != value.faq.showOnHome) {
                _sectionVisibility = _sectionVisibility.withValue(
                  'faq',
                  value.faq.showOnHome,
                );
              }
              _informationSections = value;
              _appearanceDirty = true;
            });
          },
        ),
      ),
    );
  }

  Widget _buildReviewPane(bool desktopModern) {
    return _sectionEditorPane(
      desktopModern: desktopModern,
      classicMessage: '顧客評價首頁區塊只套用在新版前台。請先在外觀設定改用新版首頁。',
      previewLabel: '預覽顧客評價',
      focusSectionId: 'reviews',
      focusSectionToken: _reviewFocusToken,
      canvasMode: 'reviews',
      sharedSourceId: HomeSharedEntrySources.reviews,
      settings: ReviewSectionSettingsPanel(
        bannerAvailable: _enabledHomeBannerCount > 0,
        setting: _informationSections,
        displayStyles: _displayStyle,
        onDisplayStyles: (value) => _updateSplitState(() {
          _displayStyle = value;
          _appearanceDirty = true;
        }),
        theme: _modernTheme,
        onChanged: (HomeInformationSectionsSetting value) {
          _updateSplitState(() {
            if (_informationSections.reviews.showOnHome !=
                value.reviews.showOnHome) {
              _sectionVisibility = _sectionVisibility.withValue(
                'reviews',
                value.reviews.showOnHome,
              );
            }
            _informationSections = value;
            _appearanceDirty = true;
          });
        },
      ),
    );
  }

  Widget _sectionEditorPane({
    required bool desktopModern,
    required String classicMessage,
    required String previewLabel,
    required String focusSectionId,
    required int focusSectionToken,
    required String canvasMode,
    required Widget settings,
    String? sharedSourceId,
  }) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          Text(classicMessage, style: const TextStyle(height: 1.4)),
        ],
      );
    }
    final Widget settingsBody = sharedSourceId == null
        ? settings
        : _withSectionDisplay(sharedSourceId, settings);
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 452,
              child: _homeCanvasPreview(
                showCaption: true,
                canvasMode: '${canvasMode}Desktop',
                focusSectionId: focusSectionId,
                focusSectionToken: focusSectionToken,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: settingsBody),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _openSectionPreview(
                title: previewLabel,
                focusSectionId: focusSectionId,
                canvasMode: canvasMode,
              ),
              icon: const Icon(Icons.smartphone_outlined),
              label: Text(previewLabel),
            ),
          ),
        ),
        Expanded(child: settingsBody),
      ],
    );
  }

  void _openSectionPreview({
    required String title,
    required String focusSectionId,
    required String canvasMode,
  }) {
    _updateSplitState(() {
      if (focusSectionId == 'quickBooking') {
        _quickBookingFocusToken++;
      } else if (focusSectionId == 'policy') {
        _policyFocusToken++;
      } else if (focusSectionId == 'faq') {
        _faqFocusToken++;
      } else if (focusSectionId == 'reviews') {
        _reviewFocusToken++;
      }
    });
    final int token = switch (focusSectionId) {
      'quickBooking' => _quickBookingFocusToken,
      'faq' => _faqFocusToken,
      'reviews' => _reviewFocusToken,
      _ => _policyFocusToken,
    };
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(title: Text(title), leading: const CloseButton()),
            body: _homeCanvasPreview(
              showCaption: false,
              canvasMode: '${canvasMode}Dialog',
              focusSectionId: focusSectionId,
              focusSectionToken: token,
              embeddedAdminPreview: false,
            ),
          ),
        );
      },
    );
  }
}
