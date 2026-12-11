part of 'shop_theme_setting_page.dart';

extension _ShopThemeSettingPageNavigation on _ShopThemeSettingPageState {
  void _onTabChanged() {
    if (_tabController.indexIsChanging || !mounted) {
      return;
    }
    _updateSplitState(() {
      if (_tabController.index == ModernHomeAppearanceTabs.rooms &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'rooms';
        _roomFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.facilities &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'facilities';
        _environmentFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.about &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'about';
        _aboutFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.news &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'announcements';
        _newsFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.quickBooking &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'quickBooking';
        _quickBookingFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.policy &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'policy';
        _policyFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.faq &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'faq';
        _faqFocusToken++;
      }
      if (_tabController.index == ModernHomeAppearanceTabs.reviews &&
          _selectedLayout == 'modern') {
        _selectedHomeSection = 'reviews';
        _reviewFocusToken++;
      }
    });
  }

  bool get _hasUnsaved {
    return _appearanceDirty || _navigationConfig != _savedNavigation;
  }

  Future<void> _confirmLeave() async {
    if (await dashboardConfirmLeave() && mounted) Navigator.of(context).pop();
  }

  Future<bool> _confirmDashboardDiscard() async {
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('尚未儲存'),
          content: const Text('導覽與外觀的修改尚未儲存，要放棄這些變更嗎？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('繼續編輯'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('放棄變更'),
            ),
          ],
        );
      },
    );
    return leave == true && mounted;
  }

  void _onAppearanceTabSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }
    final BuildContext? root = _appearanceTabBarKey.currentContext;
    if (root == null) {
      return;
    }
    ScrollableState? scrollable;
    void visit(Element element) {
      if (scrollable != null) {
        return;
      }
      if (element is StatefulElement && element.state is ScrollableState) {
        scrollable = element.state as ScrollableState;
        return;
      }
      element.visitChildren(visit);
    }

    root.visitChildElements(visit);
    final ScrollPosition? position = scrollable?.position;
    if (position == null || !position.hasContentDimensions) {
      return;
    }
    final double delta = event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
        ? event.scrollDelta.dx
        : event.scrollDelta.dy;
    if (delta == 0) {
      return;
    }
    position.jumpTo(
      (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }
}
