part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPagePersistence on _ShopThemeSettingPageState {
  Future<void> _loadSettings() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get();

      if (!mounted) return;
      final shopData = snapshot.data();
      final suiteId = StorefrontTemplateSuite.activeId(shopData);
      _pageStyleMatch = suiteId == null
          ? null
          : StorefrontTemplateService(
              FirebaseFirestore.instance,
            ).watchPageMatch(widget.shopId, suiteId);

      _shopPhone = (shopData?['phone'] ?? '').toString().trim();
      _shopLineUrl = (shopData?['lineUrl'] ?? '').toString().trim();
      _shopFacebookUrl = (shopData?['fbUrl'] ?? '').toString().trim();
      _shopInstagramUrl = (shopData?['igUrl'] ?? '').toString().trim();

      final rawFloatingButton = shopData?['floatingContactButton'];

      if (rawFloatingButton is Map) {
        final floatingButton = Map<String, dynamic>.from(rawFloatingButton);

        _floatingButtonEnabled = floatingButton['enabled'] == true;
        final String loadedType = (floatingButton['type'] ?? '')
            .toString()
            .trim();
        _floatingButtonType = loadedType.isEmpty
            ? ShopChatService.floatingTypePetnestChat
            : loadedType;

        final loadedSize = (floatingButton['size'] ?? 'medium').toString();

        _floatingButtonSize =
            const ['small', 'medium', 'large'].contains(loadedSize)
            ? loadedSize
            : 'medium';

        _floatingButtonLabelController.text = (floatingButton['label'] ?? '')
            .toString();
        _chatProvisioned =
            shopData?['storeChatEnabled'] == true ||
            loadedType == ShopChatService.floatingTypePetnestChat;
      }
      if (shopData?['storeChatEnabled'] == true) {
        _chatProvisioned = true;
      }

      _modernLogoUrl = (shopData?['logoUrl'] ?? '').toString().trim();
      _enabledHomeBannerCount = shopData == null
          ? 0
          : HomeBannerService.instance
                .parseEnabledFrontBanners(Map<String, dynamic>.from(shopData))
                .length;

      final rawAppearance = shopData?['homeAppearance'];

      if (rawAppearance is Map) {
        final appearance = Map<String, dynamic>.from(rawAppearance);

        _selectedLayout = (appearance['layout'] ?? 'classic').toString();

        if (_selectedLayout != 'classic' && _selectedLayout != 'modern') {
          _selectedLayout = 'classic';
        }

        final legacySettings = <String, String>{
          'theme': (appearance['theme'] ?? 'warmOrange').toString(),
          'background': (appearance['background'] ?? 'warmWhite').toString(),
          'cardStyle': (appearance['cardStyle'] ?? 'standard').toString(),
          'iconStyle': (appearance['iconStyle'] ?? 'circle').toString(),
          'density': (appearance['density'] ?? 'comfortable').toString(),
        };

        for (final layout in ['classic', 'modern']) {
          final rawLayoutSettings = appearance[layout];

          final layoutData = rawLayoutSettings is Map
              ? Map<String, dynamic>.from(rawLayoutSettings)
              : <String, dynamic>{};

          _layoutSettings[layout] = {
            'theme': (layoutData['theme'] ?? legacySettings['theme']!)
                .toString(),
            'background':
                (layoutData['background'] ?? legacySettings['background']!)
                    .toString(),
            'cardStyle':
                (layoutData['cardStyle'] ?? legacySettings['cardStyle']!)
                    .toString(),
            'iconStyle':
                (layoutData['iconStyle'] ?? legacySettings['iconStyle']!)
                    .toString(),
            'density': (layoutData['density'] ?? legacySettings['density']!)
                .toString(),
          };
        }

        _applySelectedLayoutSettings();
        final rawModernAppearance = appearance['modern'];

        final modernAppearance = rawModernAppearance is Map
            ? Map<String, dynamic>.from(rawModernAppearance)
            : <String, dynamic>{};
        _modernTheme = HomeThemeModel.fromMap(
          modernAppearance['themeColors'],
          fallback: HomeThemeModel.modernDefault,
        );
        _colorEntryTheme = _modernTheme;

        _modernHeaderSubtitleController.text =
            StoreBrandTextPolicy.sanitizeSubtitle(
              (modernAppearance['headerSubtitle'] ?? '讓每一隻貓咪都有溫暖的家').toString(),
            );
        _modernBannerTitleController.text =
            (modernAppearance['bannerTitle'] ?? '安心住宿').toString();
        _modernBannerSubtitleController.text =
            (modernAppearance['bannerSubtitle'] ?? '毛孩的第二個家').toString();

        _modernBannerButtonTextController.text =
            (modernAppearance['bannerButtonText'] ?? '立即預約住宿').toString();

        _modernBannerTitleStyle = HomeTextStyleModel.fromMap(
          modernAppearance['bannerTitleStyle'],
          fallback: const HomeTextStyleModel(
            fontSize: 22,
            colorValue: 0xFFFFFFFF,
            isBold: true,
            hasShadow: true,
            alignment: 'left',
          ),
        );

        _modernBannerSubtitleStyle = HomeTextStyleModel.fromMap(
          modernAppearance['bannerSubtitleStyle'],
          fallback: const HomeTextStyleModel(
            fontSize: 13,
            colorValue: 0xFFFFFFFF,
            isBold: true,
            hasShadow: true,
            alignment: 'left',
          ),
        );

        final rawButtonColor = modernAppearance['bannerButtonColor'];
        _modernBannerButtonColorValue = rawButtonColor is num
            ? rawButtonColor.toInt()
            : 0xFFFF7A1A;

        final rawButtonTextColor = modernAppearance['bannerButtonTextColor'];

        _modernBannerButtonTextColorValue = rawButtonTextColor is num
            ? rawButtonTextColor.toInt()
            : 0xFFFFFFFF;
        _modernBannerFrame = ModernBannerFrameSetting.fromMap(modernAppearance);
        _homeSectionOrder = HomeSectionOrder.normalize(
          modernAppearance['homeSectionOrder'],
        );
        _roomSection = HomeRoomSectionSetting.fromMap(
          modernAppearance['roomSection'],
        );
        final homePresentation = HomeSectionVisibility.read(modernAppearance);
        _sharedEntrySection = homePresentation.shared;
        _sectionVisibility = homePresentation.visibility;
        _displayStyle = HomeDisplayStyleSetting.fromMap(
          modernAppearance[HomeDisplayStyleSetting.mapKey],
        );
        _environmentSection = HomeEnvironmentSectionSetting.fromMap(
          modernAppearance['environmentSection'],
        );
        _aboutSection = HomeAboutSectionSetting.fromMap(
          modernAppearance['aboutSection'],
        );
        _desktopLayout = HomeDesktopLayoutSetting.fromMap(
          modernAppearance[HomeDesktopLayoutSetting.mapKey],
        );
        _shopInfo = HomeShopInfoSetting.fromMap(
          modernAppearance[HomeShopInfoSetting.mapKey],
        );
        _newsSection = HomeNewsSectionSetting.fromMap(
          modernAppearance['newsSection'],
        );
        _quickBookingSection = HomeQuickBookingSectionSetting.fromMap(
          modernAppearance['quickBookingSection'],
        );
        _informationSections = HomeInformationSectionsSetting.fromMap(
          modernAppearance['informationSections'],
        );
        _quickActions = HomeQuickActionSetting.fromMap(
          modernAppearance[HomeQuickActionSetting.mapKey],
        );
        _appearancePresetId = homeAppearancePresetById(
          modernAppearance[homeAppearancePresetIdKey]?.toString(),
        )?.id;
        _browsingPresetId = null;
        _showStayServiceStrip =
            modernAppearance['showStayServiceStrip'] != false;
        _brandStyle = StoreBrandStyle.fromMap(
          modernAppearance,
          logoUrl: _modernLogoUrl,
        );

        final storeHomeSetting = ModernStoreHomeSetting.fromMap(
          modernAppearance,
        );
        _showFeaturedStoreProducts = storeHomeSetting.showFeaturedProducts;
        _featuredStoreTitleController.text = storeHomeSetting.featuredTitle;
        _showStoreBanner = storeHomeSetting.showStoreBanner;
        _loadedStoreHomeSetting = storeHomeSetting;
        _storeBannerTitleController.text = storeHomeSetting.storeBannerTitle;
        _storeBannerSubtitleController.text =
            storeHomeSetting.storeBannerSubtitle;
        _storeBannerButtonTextController.text =
            storeHomeSetting.storeBannerButtonText;
        _storeCardBackgroundFit = storeHomeSetting.storeBannerBackgroundFit;
        _storeCardBackgroundAlignment =
            storeHomeSetting.storeBannerBackgroundAlignment;
        _storeCardOverlayPreset = storeHomeSetting.storeBannerOverlayPreset;
        _storeCardOverlayTone = storeHomeSetting.storeBannerOverlayTone;
        _storeCardTitleColorPreset =
            storeHomeSetting.storeBannerTitleColorPreset;
        _storeCardSubtitleColorPreset =
            storeHomeSetting.storeBannerSubtitleColorPreset;
        _storeCardButtonColorPreset =
            storeHomeSetting.storeBannerButtonColorPreset;
        _storeCardContentPosition = storeHomeSetting.storeBannerContentPosition;
        _featuredProductLayout = storeHomeSetting.featuredProductLayout;
        _storeEntryLayout = storeHomeSetting.storeEntryLayout;
        _storeEntryPlacement = storeHomeSetting.storeEntryPlacement;
        _storeSectionTitle = storeHomeSetting.storeSectionTitle;
        _storeHeadingAccent = storeHomeSetting.storeHeadingAccent;
        _storeEntrySecondImageUrl = storeHomeSetting.storeEntrySecondImageUrl;
        _storeEntrySecondImagePath =
            storeHomeSetting.storeEntrySecondImageStoragePath;
        _committedStoreCardImageUrl = storeHomeSetting.storeBannerImageUrl;
        _committedStoreCardImagePath =
            storeHomeSetting.storeBannerImageStoragePath;
        _loadedShop = shopData == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(shopData);
        _navigationConfig = FrontendNavigationConfig.fromMap(modernAppearance);
        _savedNavigation = _navigationConfig;
        _appearanceDirty = false;
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('讀取外觀設定失敗：$error')));
    } finally {
      if (!mounted) return;

      _updateSplitState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (_isSaving || _isUploadingSectionPhoto) return;

    _updateSplitState(() {
      _isSaving = true;
    });

    try {
      _storeSelectedLayoutSettings();
      final ModernStoreHomeSetting storeHomeForSave =
          await _storeHomeSettingForSave();

      final homeDraft = <String, dynamic>{
        'homeAppearance': {
          'layout': _selectedLayout,
          'classic': Map<String, String>.from(_layoutSettings['classic']!),
          'modern': {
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

            'themeColors': {
              ..._modernTheme.toMap(),
              // Firestore merges nested leaves. Remove old explicit overrides
              // when the shop switches to linked button colors.
              if (_modernTheme.buttonFollowsPrimary)
                'buttonBackgroundColor': FieldValue.delete(),
              'buttonTextMode': _modernTheme.buttonTextMode,
              if (_modernTheme.buttonTextMode != 'custom')
                'buttonTextColor': FieldValue.delete(),
            },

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

            ...storeHomeForSave.toMap(),
            ..._navigationConfig.toMap(),
          },
        },
        'floatingContactButton': {
          'enabled': _floatingButtonEnabled,
          'type': _floatingButtonType,
          'size': _floatingButtonSize,
          'label': _floatingButtonLabelController.text.trim(),
        },
        'storeChatEnabled':
            _chatProvisioned ||
            _floatingButtonType == ShopChatService.floatingTypePetnestChat,
      };
      final suiteId = _pendingSuiteId;
      if (suiteId != null && _selectedLayout == 'modern') {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) throw StateError('請先登入');
        final service = StorefrontTemplateService(FirebaseFirestore.instance);
        await service.apply(
          shopId: widget.shopId,
          presetId: suiteId,
          homeDraft: homeDraft,
          uid: uid,
        );
        _pageStyleMatch = service.watchPageMatch(widget.shopId, suiteId);
      } else {
        await FirebaseFirestore.instance
            .collection('shops')
            .doc(widget.shopId)
            .set(homeDraft, SetOptions(merge: true));
      }
      _pendingSuiteId = null;

      await _storeEntryEditorKey.currentState?.acceptSaved(storeHomeForSave);
      _adoptStoreHome(storeHomeForSave);
      _savedNavigation = _navigationConfig;
      _appearanceDirty = false;

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('前台外觀設定已儲存')));
    } on FirebaseException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.code == 'permission-denied'
                ? '儲存失敗：Firestore 權限尚未開放'
                : '儲存失敗：${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('儲存失敗：$error')));
    } finally {
      if (!mounted) return;

      _updateSplitState(() {
        _isSaving = false;
      });
    }
  }
}
