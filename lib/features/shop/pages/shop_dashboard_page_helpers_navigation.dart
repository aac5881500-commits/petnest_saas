part of 'shop_dashboard_page.dart';

extension _ShopDashboardPageNavigation on _ShopDashboardPageState {
  void _onCatNavigationChanged() {
    if (!mounted) return;
    final detail = _catNavigation.hasDetail;
    _closeConflictingFrontendPreview();
    if (detail == _catDetailWasOpen) return;
    if (detail != _catDetailWasOpen) {
      _catDetailWasOpen = detail;
      _dashboardVisit++;
      if (!detail) _welcomeScheduled = false;
    }
    _updateSplitState(() {});
  }

  void _onBasicNavigationChanged() {
    final detailOpen = _basicNavigation.hasDetail;
    if (mounted) _closeConflictingFrontendPreview();
    if (!mounted || detailOpen == _basicDetailWasOpen) return;
    _basicDetailWasOpen = detailOpen;
    _dashboardVisit++;
    _updateSplitState(() {
      if (!detailOpen) _welcomeScheduled = false;
    });
  }

  Future<void> _returnToPlatformHome() async {
    if (InspectionOwnerContext.active) {
      InspectionOwnerContext.onExit?.call();
      return;
    }
    if (_returningToPlatform) return;
    _returningToPlatform = true;
    try {
      if (!await _basicNavigation.confirmLeave() ||
          !await _catNavigation.confirmLeave() ||
          !mounted) {
        return;
      }
      final navigator = Navigator.of(context, rootNavigator: true);
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      } else {
        await navigator.pushReplacement<void, void>(
          MaterialPageRoute<void>(builder: (_) => const HomePage()),
        );
      }
    } finally {
      _returningToPlatform = false;
    }
  }
}
