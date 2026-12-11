part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageNavigationEditor on _ShopThemeSettingPageState {
  Widget _buildShopInfoPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return const Center(child: Text('請先在外觀設定改用新版首頁，再設定店家資訊。'));
    }
    final intro = _loadedShop['environmentIntro'];
    final settings = _withHeadingAccentColor(
      'shopInfo',
      ShopInfoSettingsPanel(
        shopId: widget.shopId,
        defaultIntro:
            (_loadedShop['aboutDescription'] ?? '').toString().trim().isNotEmpty
            ? _loadedShop['aboutDescription'].toString()
            : (_loadedShop['description'] ?? _loadedShop['aboutSubtitle'] ?? '')
                  .toString(),
        onBusyChanged: (busy) {
          if (mounted) _updateSplitState(() => _isUploadingSectionPhoto = busy);
        },
        setting: _shopInfo,
        imageChoices: HomeAboutSectionSetting.imageChoices(
          shop: _loadedShop,
          environmentIntro: intro is Map
              ? Map<String, dynamic>.from(intro)
              : const {},
        ),
        onManage: () => _openAppearanceContent(
          ShopPermissionKeys.manageFrontendContent,
          (_) => ShopAboutManagePage(shopId: widget.shopId),
        ),
        onChanged: (value) => _updateSplitState(() {
          _shopInfo = value;
          _appearanceDirty = true;
          _shopInfoFocusToken++;
        }),
      ),
    );
    Widget preview() => _homeCanvasPreview(
      showCaption: desktopModern,
      canvasMode: 'navigationShopInfo',
      embeddedAdminPreview: false,
      focusSectionId: 'shopInfo',
      focusSectionToken: _shopInfoFocusToken,
    );
    if (desktopModern) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 452, child: preview()),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: settings),
                  _saveBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('預覽'),
                icon: Icon(Icons.smartphone_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('設定'),
                icon: Icon(Icons.tune),
              ),
            ],
            selected: {_homeCanvasPane},
            onSelectionChanged: (v) =>
                _updateSplitState(() => _homeCanvasPane = v.first),
          ),
        ),
        Expanded(child: _homeCanvasPane == 0 ? preview() : settings),
      ],
    );
  }

  Widget _buildNavigationPane(bool desktopModern) {
    if (_selectedLayout != 'modern') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const <Widget>[
          Text('導覽設定只套用在新版前台。請先在外觀設定改用新版首頁。', style: TextStyle(height: 1.4)),
        ],
      );
    }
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
                canvasMode: 'navigationDesktop',
                embeddedAdminPreview: false,
              ),
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, color: Color(0xFFE6E8EC)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: _navigationSettingsScroll()),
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
          child: SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(
                value: 0,
                label: Text('預覽'),
                icon: Icon(Icons.smartphone_outlined),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text('設定'),
                icon: Icon(Icons.tune),
              ),
            ],
            selected: <int>{_homeCanvasPane},
            onSelectionChanged: (Set<int> value) {
              _updateSplitState(() => _homeCanvasPane = value.first);
            },
          ),
        ),
        Expanded(
          child: _homeCanvasPane == 0
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: _homeCanvasPreview(
                    showCaption: false,
                    canvasMode: 'navigationMobile',
                    embeddedAdminPreview: false,
                  ),
                )
              : _navigationSettingsScroll(),
        ),
      ],
    );
  }

  Widget _navigationSettingsScroll() {
    return Scrollbar(
      controller: _navigationScroll,
      thumbVisibility: true,
      child: ListView(
        controller: _navigationScroll,
        primary: false,
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 24),
        children: <Widget>[
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  FrontendNavigationPanel(
                    drawerAppearance: _buildModernDrawerSettings(),
                    config: _navigationConfig,
                    shopState: _navShopState,
                    onChanged: (FrontendNavigationConfig value) {
                      _updateSplitState(() {
                        _navigationConfig = value;
                        _appearanceDirty = true;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
