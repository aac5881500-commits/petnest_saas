part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageWorkspace on _ShopThemeSettingPageState {
  Widget _buildAppearancePane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return _classicAppearanceList();
    }
    if (desktopModern) {
      return _modernDesktopWorkspace();
    }
    return _modernMobileWorkspace();
  }

  bool get _desktopModernLayout =>
      MediaQuery.sizeOf(context).width >= 1100 && _selectedLayout == 'modern';

  void _selectHomeSection(String sectionId) {
    final int? tab = ModernHomeAppearanceTabs.sectionTab(sectionId);
    if (tab != null) {
      _updateSplitState(() {
        _selectedHomeSection = sectionId;
        if (sectionId == 'policy') {
          _policyFocusToken++;
        } else if (sectionId == 'faq') {
          _faqFocusToken++;
        } else if (sectionId == 'reviews') {
          _reviewFocusToken++;
        } else if (sectionId == 'rooms') {
          _roomFocusToken++;
        } else if (sectionId == 'facilities') {
          _environmentFocusToken++;
        } else if (sectionId == 'about') {
          _aboutFocusToken++;
        } else if (sectionId == 'announcements') {
          _newsFocusToken++;
        } else if (sectionId == 'quickBooking') {
          _quickBookingFocusToken++;
        }
      });
      if (_tabController.index != tab) {
        _tabController.animateTo(tab);
      }
      return;
    }
    final int category = AppearanceCategories.forSection(sectionId);
    _updateSplitState(() {
      _selectedHomeSection = sectionId;
      _appearanceCategory = category;
      if (!_desktopModernLayout) {
        _appearanceCanvasPane = 1;
      }
    });
    if (_tabController.index != ModernHomeAppearanceTabs.appearance) {
      _tabController.animateTo(ModernHomeAppearanceTabs.appearance);
    }
  }

  String _pendingSectionLabel(String? sectionId) {
    switch (sectionId) {
      case 'facilities':
        return '設備特色';
      case 'announcements':
        return '最新公告';
      case 'dailyCare':
        return '住宿日誌';
      case 'services':
        return '住宿服務';
      case 'footer':
        return '店家資訊';
      default:
        return '此區塊';
    }
  }

  bool get _pendingSectionSelected {
    switch (_selectedHomeSection) {
      case 'facilities':
      case 'announcements':
      case 'dailyCare':
      case 'services':
      case 'footer':
        return true;
      default:
        return false;
    }
  }

  Widget _homeCanvasPreview({
    required bool showCaption,
    required String canvasMode,
    bool embeddedAdminPreview = true,
    String? focusSectionId,
    int focusSectionToken = 0,
  }) {
    return ModernHomeEditorPreview(
      shopId: widget.shopId,
      onNewsAvailability: (value) {
        if (!mounted) return;
        final before = _newsAvailabilityText;
        _newsAvailability = value;
        if (before != _newsAvailabilityText) _updateSplitState(() {});
      },
      draftModernAppearance: _previewModernAppearance,
      draftLogoUrl: _modernLogoUrl,
      draftFloatingContact: _draftFloatingContact,
      draftStoreChatEnabled: _chatReady,
      showCaption: showCaption,
      showPhoneChrome: false,
      layoutCanvas: true,
      isEmbeddedAdminPreview: embeddedAdminPreview,
      canvasMode: canvasMode,
      frameWidth: 390,
      selectedSectionId: _selectedHomeSection,
      focusSectionId: focusSectionId,
      focusSectionToken: focusSectionToken,
      selectedRoomTypeId: _selectedRoomTypeId,
      onSelectRoomType: (String roomTypeId) {
        _updateSplitState(() {
          _selectedRoomTypeId = roomTypeId.isEmpty ? null : roomTypeId;
        });
      },
      onSelectSection: _selectHomeSection,
      onBrandStyleChanged: (StoreBrandStyle style) {
        _updateSplitState(() {
          _brandStyle = style;
          _appearanceDirty = true;
        });
      },
      onHomeSectionOrderChanged: (List<String> order) {
        _updateSplitState(() {
          _homeSectionOrder = HomeSectionOrder.normalize(order);
          _appearanceDirty = true;
        });
      },
    );
  }

  Widget _classicAppearanceList() {
    return Scrollbar(
      controller: _appearanceScroll,
      thumbVisibility: true,
      child: ListView(
        controller: _appearanceScroll,
        primary: false,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          _appearancePresetStrip(),
          const SizedBox(height: 18),
          _buildSectionTitle(
            icon: Icons.view_quilt_outlined,
            title: '首頁版型',
            description: '選擇顧客進入店家首頁時看到的排版',
          ),
          const SizedBox(height: 10),
          _buildLayoutSelector(),
          const SizedBox(height: 24),
          _buildSectionTitle(
            icon: Icons.palette_outlined,
            title: '主題顏色',
            description: '控制按鈕、圖示與重點文字的主要顏色',
          ),
          const SizedBox(height: 10),
          _buildThemeSelector(),
          const SizedBox(height: 24),
          _buildSectionTitle(
            icon: Icons.format_paint_outlined,
            title: '背景顏色',
            description: '選擇店家前台整體背景色',
          ),
          const SizedBox(height: 10),
          _buildBackgroundSelector(),
          const SizedBox(height: 24),
          SwitchListTile(
            title: const Text('顯示原有服務入口列'),
            subtitle: const Text('與獨立環境、關於我們展示分開控制。'),
            value: _showStayServiceStrip,
            onChanged: (v) => _updateSplitState(() {
              _showStayServiceStrip = v;
              _appearanceDirty = true;
            }),
          ),
          _roleActionCards(),
        ],
      ),
    );
  }

  Widget _modernDesktopWorkspace() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double previewWidth = (constraints.maxWidth * 0.30).clamp(
          360.0,
          480.0,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                width: previewWidth,
                child: _homeCanvasPreview(
                  showCaption: true,
                  canvasMode: 'desktop',
                  focusSectionId:
                      _appearanceCategory == AppearanceCategories.store
                      ? _storePreviewSectionId
                      : null,
                  focusSectionToken: _storePreviewFocusToken,
                ),
              ),
              const SizedBox(width: 12),
              const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
              const SizedBox(width: 12),
              Expanded(child: _appearanceSettingsColumn(showSave: true)),
            ],
          ),
        );
      },
    );
  }

  Widget _appearanceSettingsColumn({required bool showSave}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Column(
            children: <Widget>[
              Expanded(child: _appearanceCategoryStack()),
              if (showSave) _saveBar(),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 112,
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.only(bottom: 12),
            child: AppearanceCategoryRail(
              selected: _appearanceCategory,
              onSelected: _selectAppearanceCategory,
            ),
          ),
        ),
      ],
    );
  }

  Widget _appearanceCategoryStack() {
    return IndexedStack(
      index: _appearanceCategory.clamp(0, AppearanceCategories.length - 1),
      sizing: StackFit.expand,
      children: <Widget>[
        for (int index = 0; index < AppearanceCategories.length; index++)
          _appearanceCategoryScroll(index),
      ],
    );
  }

  Widget _appearanceCategoryScroll(int index) {
    return Scrollbar(
      controller: _appearanceCategoryScrolls[index],
      thumbVisibility: true,
      child: ListView(
        controller: _appearanceCategoryScrolls[index],
        primary: false,
        padding: const EdgeInsets.fromLTRB(0, 4, 4, 24),
        children: <Widget>[
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _appearanceCategoryHeading(index),
                  ..._appearanceCategoryChildren(index),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modernMobileWorkspace() {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: Text('預覽'),
                  icon: Icon(Icons.smartphone_outlined),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text('編輯外觀'),
                  icon: Icon(Icons.tune),
                ),
              ],
              selected: <int>{_appearanceCanvasPane},
              onSelectionChanged: (Set<int> value) {
                _updateSplitState(() => _appearanceCanvasPane = value.first);
              },
            ),
          ),
        ),
        Expanded(
          child: _appearanceCanvasPane == 0
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: _homeCanvasPreview(
                    showCaption: false,
                    canvasMode: 'mobile',
                    focusSectionId:
                        _appearanceCategory == AppearanceCategories.store
                        ? _storePreviewSectionId
                        : null,
                    focusSectionToken: _storePreviewFocusToken,
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                  child: Column(
                    children: <Widget>[
                      _appearanceCategorySelector(),
                      const SizedBox(height: 8),
                      Expanded(child: _appearanceCategoryStack()),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _appearanceCategoryHeading(int index) {
    final AppearanceCategoryItem item = AppearanceCategories.of(index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            item.label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            item.description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _appearanceCategorySelector() {
    return AppearanceCategoryMobileNav(
      selected: _appearanceCategory,
      onSelected: _selectAppearanceCategory,
    );
  }

  void _selectAppearanceCategory(int value) {
    _updateSplitState(() => _appearanceCategory = value);
    final ScrollController controller = _appearanceCategoryScrolls[value];
    if (controller.hasClients) {
      controller.jumpTo(0);
    }
  }

  List<Widget> _appearanceCategoryChildren(int index) {
    return switch (index) {
      AppearanceCategories.presets => _presetCategory(),
      AppearanceCategories.brand => _brandCategory(),
      AppearanceCategories.cards => _sharedCardCategory(),
      AppearanceCategories.banners => _bannerCategory(),
      AppearanceCategories.store => _storeEntryCategory(),
      AppearanceCategories.background => _backgroundCategory(),
      AppearanceCategories.floatingContact => [
        _roleActionCards(floatingOnly: true),
      ],
      _ => _otherAppearanceCategory(),
    };
  }

  Widget _roleActionCards({bool floatingOnly = false}) {
    return FrontendRoleActionsPanel(
      showQuickActions: !floatingOnly,
      showFloating: floatingOnly,
      floatingEnabled: _floatingButtonEnabled,
      floatingType: _floatingButtonType,
      floatingSize: _floatingButtonSize,
      labelController: _floatingButtonLabelController,
      quickActions: _quickActions,
      gate: _shortcutGate(),
      onFloatingEnabled: (bool value) {
        _updateSplitState(() {
          _floatingButtonEnabled = value;
          if (value &&
              _floatingButtonType == ShopChatService.floatingTypePetnestChat) {
            _chatProvisioned = true;
          }
          _appearanceDirty = true;
        });
      },
      onFloatingType: (String value) {
        _updateSplitState(() {
          _floatingButtonType = value;
          if (value == ShopChatService.floatingTypePetnestChat) {
            _chatProvisioned = true;
          }
          _appearanceDirty = true;
        });
      },
      onFloatingSize: (String value) {
        _updateSplitState(() {
          _floatingButtonSize = value;
          _appearanceDirty = true;
        });
      },
      onQuickActions: (HomeQuickActionSetting value) {
        _updateSplitState(() {
          _quickActions = value;
          _appearanceDirty = true;
        });
      },
      onLabelChanged: () {
        _updateSplitState(() => _appearanceDirty = true);
      },
    );
  }

  Widget _editorCard({
    required String title,
    required String subtitle,
    required Widget child,
    String? summary,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6E8EC)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      summary,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF9A5B12),
                      ),
                    ),
                  ],
                  if (trailing != null) trailing,
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget _saveBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: FilledButton.icon(
          onPressed: _isSaving || _isUploadingSectionPhoto
              ? null
              : _saveSettings,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_isSaving ? '儲存中...' : '儲存外觀設定'),
        ),
      ),
    );
  }

  bool get _hasAvailableContactMethod {
    return _shopPhone.isNotEmpty ||
        _shopLineUrl.isNotEmpty ||
        _shopFacebookUrl.isNotEmpty ||
        _shopInstagramUrl.isNotEmpty;
  }
}
