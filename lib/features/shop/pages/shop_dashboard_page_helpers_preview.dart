part of 'shop_dashboard_page.dart';

extension _ShopDashboardPagePreview on _ShopDashboardPageState {
  String _frontendPrefUid() {
    return FirebaseAuth.instance.currentUser?.uid ?? 'anon';
  }

  String _frontendOpenPrefKey() {
    return 'shop_dashboard_frontend_open_${_frontendPrefUid()}_${widget.shopId}';
  }

  Future<void> _loadFrontendPrefs() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    _updateSplitState(() {
      _frontendOpenPref = prefs.getBool(_frontendOpenPrefKey()) ?? false;
      _frontendPrefsLoaded = true;
    });
  }

  Future<void> _saveFrontendOpen(bool open) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_frontendOpenPrefKey(), open);
  }

  double _chatDockWidth(double pageWidth) {
    final bool desktopChatOpen =
        _can(ShopPermissionKeys.manageChat) &&
        ShopChatLayout.shouldShowDesktopDock(
          pageWidth: pageWidth,
          inboxOpen: _workspace.chat.inboxOpen,
        );
    if (!desktopChatOpen) {
      return 0;
    }
    return ShopChatLayout.dockWidthFor(pageWidth);
  }

  /// 判斷內嵌前台時，要先扣掉聊天桌機欄已占用的寬度。
  double _frontendAvailableWidth(double pageWidth, {double? viewportWidth}) {
    final double available =
        pageWidth - _chatDockWidth(viewportWidth ?? pageWidth);
    if (available < 0) {
      return 0;
    }
    return available;
  }

  bool get _editorHasLivePreview =>
      ShopFrontendPreviewPolicy.hasLivePreview(_basicNavigation.selected) ||
      ShopFrontendPreviewPolicy.hasLivePreview(_catNavigation.selected);

  void _closeConflictingFrontendPreview() {
    if (_editorHasLivePreview) _closeFrontendPanel();
  }

  void _toggleFrontendPanel() {
    final bool next = !_frontendOpenPref;
    _updateSplitState(() {
      _frontendOpenPref = next;
      if (!next) {
        _frontendExpanded = false;
      }
    });
    _saveFrontendOpen(next);
  }

  void _openFrontendPanel() {
    _updateSplitState(() {
      _frontendOpenPref = true;
    });
    _saveFrontendOpen(true);
  }

  void _closeFrontendPanel() {
    if (!_frontendOpenPref && !_frontendExpanded) {
      return;
    }
    _updateSplitState(() {
      _frontendOpenPref = false;
      _frontendExpanded = false;
    });
    _saveFrontendOpen(false);
  }

  void _toggleFrontendExpand() {
    _updateSplitState(() {
      _frontendExpanded = !_frontendExpanded;
      if (_frontendExpanded) {
        _frontendOpenPref = true;
      }
    });
    _saveFrontendOpen(true);
  }

  Future<void> _openFullscreenFrontendPreview({required String shopCode}) {
    return ShopFrontendPreviewPage.open(
      context,
      shopId: widget.shopId,
      shopCode: shopCode,
    );
  }

  void _handleFrontendPreview({
    required String shopCode,
    required double pageWidth,
    bool forceOpen = false,
  }) {
    if (_editorHasLivePreview ||
        !ShopFrontendPreviewFrame.canShowInlinePreview(pageWidth)) {
      _closeFrontendPanel();
      _openFullscreenFrontendPreview(shopCode: shopCode);
      return;
    }
    if (forceOpen) {
      _openFrontendPanel();
      return;
    }
    _toggleFrontendPanel();
  }

  Widget _buildFrontendAppBarButton({
    required bool canUse,
    required bool isProfileComplete,
    required bool canUsePublicPage,
    required bool panelOpen,
    required bool showLabel,
    required String shopCode,
    required double pageWidth,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String tooltip;
    if (!isProfileComplete) {
      tooltip = '請先完成基本資料';
    } else if (!canUsePublicPage) {
      tooltip = '升級方案解鎖';
    } else if (_editorHasLivePreview) {
      tooltip = '開啟獨立全畫面前台預覽（保留目前編輯）';
    } else if (!ShopFrontendPreviewFrame.canShowInlinePreview(pageWidth)) {
      tooltip = '預覽';
    } else {
      tooltip = panelOpen ? '收起前台預覽' : '開啟前台預覽';
    }

    final VoidCallback? onPressed = !canUse
        ? null
        : () =>
              _handleFrontendPreview(shopCode: shopCode, pageWidth: pageWidth);

    final bool selected = canUse && panelOpen;
    final Color? selectedColor = selected ? colors.primary : null;

    if (showLabel) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Tooltip(
          message: tooltip,
          child: TextButton.icon(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: selectedColor ?? _DashboardLayout.ink,
              backgroundColor: selected
                  ? colors.primary.withValues(alpha: 0.12)
                  : Colors.transparent,
            ),
            icon: Icon(Icons.storefront_outlined, color: selectedColor),
            label: Text(
              ShopFrontendPreviewFrame.canShowInlinePreview(pageWidth)
                  ? '前台'
                  : '預覽',
            ),
          ),
        ),
      );
    }

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: selected
          ? IconButton.styleFrom(
              backgroundColor: colors.primary.withValues(alpha: 0.12),
              foregroundColor: colors.primary,
            )
          : null,
      icon: const Icon(Icons.storefront_outlined),
    );
  }
}
