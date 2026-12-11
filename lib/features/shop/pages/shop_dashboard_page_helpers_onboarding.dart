part of 'shop_dashboard_page.dart';

extension _ShopDashboardPageOnboarding on _ShopDashboardPageState {
  void _initFeatureTour() {
    _featureTour = ShopFeatureTourController(
      uid: FirebaseAuth.instance.currentUser?.uid ?? '',
      shopId: widget.shopId,
    );
    _featureTour.load().then((_) {
      if (mounted) _consumeFeatureTour();
    });
    _featureTour.canStart = () async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final shopId = widget.shopId;
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .get(const GetOptions(source: Source.server));
        final data = snapshot.data();
        final rooms = await StayBookingReadiness.load(shopId);
        final policy = await ShopPolicyService.instance.hasEffectiveStayPolicy(
          shopId,
        );
        if (!mounted ||
            widget.shopId != shopId ||
            FirebaseAuth.instance.currentUser?.uid != uid) {
          return false;
        }
        final ready =
            data != null &&
            isPhoneSetupCompleted(data) &&
            isAddressSetupCompleted(data) &&
            StayBookingReadiness.requested(data) &&
            rooms.ready &&
            policy;
        if (!ready) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('請先完成基本資料、可用房間、入住條款及正式開放住宿預約，再認識後台。')),
          );
        }
        return ready;
      } catch (_) {
        if (mounted && widget.shopId == shopId) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('開店狀態確認失敗，請稍後再試。')));
        }
        return false;
      }
    };
  }

  void _consumeFeatureTour() {
    final request = ShopFeatureTourRequest.pending.value;
    if (!mounted ||
        !_featureTour.loaded ||
        !_roleLoaded ||
        _featureTour.selectCat == null ||
        _tourHandoffInProgress ||
        ModalRoute.of(context)?.isCurrent != true ||
        request != (_featureTour.uid, widget.shopId)) {
      return;
    }
    _tourHandoffInProgress = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted ||
            ModalRoute.of(context)?.isCurrent != true ||
            ShopFeatureTourRequest.pending.value != request) {
          return;
        }
        await _featureTour.start();
        if (mounted && ShopFeatureTourRequest.pending.value == request) {
          ShopFeatureTourRequest.pending.value = null;
        }
      } finally {
        _tourHandoffInProgress = false;
      }
    });
  }

  bool _canPresentWelcome(int visit) {
    return mounted &&
        !_basicNavigation.hasDetail &&
        !_catNavigation.hasDetail &&
        visit == _dashboardVisit &&
        ModalRoute.of(context)?.isCurrent == true;
  }

  bool _isProfileComplete(Map<String, dynamic> shop) {
    return isPhoneSetupCompleted(shop) && isAddressSetupCompleted(shop);
  }

  void _scheduleAdminWelcome(Map<String, dynamic> shop) {
    if (InspectionOwnerContext.active) return;
    if (_welcomeScheduled ||
        _basicNavigation.hasDetail ||
        _catNavigation.hasDetail ||
        !_roleLoaded ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final eligible =
        _currentUserRole == ShopRoles.owner &&
        uid != null &&
        (shop['ownerUid'] ?? '').toString() == uid &&
        ShopAdminWelcome.isNewShop(shop);
    if (!eligible) {
      _welcomeScheduled = true;
      return;
    }
    _welcomeScheduled = true;
    final visit = _dashboardVisit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_canPresentWelcome(visit)) _openAdminWelcome(visit);
    });
  }

  Future<void> _openAdminWelcome(int visit) async {
    if (!_canPresentWelcome(visit)) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    Map<String, dynamic>? shop;
    Map<String, dynamic>? userData;
    try {
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get(const GetOptions(source: Source.server));
      if (!_canPresentWelcome(visit)) return;
      shop = shopDoc.data();
      if (shop == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      userData = doc.data();
    } catch (_) {
      return;
    }
    if (!_canPresentWelcome(visit) ||
        FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return;
    }
    final show = ShopAdminWelcome.shouldShow(
      shop: shop,
      shopId: widget.shopId,
      uid: user.uid,
      role: _currentUserRole,
      userLoaded: true,
      userData: userData,
    );
    final needsRequiredInfo =
        _currentUserRole == ShopRoles.owner &&
        (shop['ownerUid'] ?? '').toString() == user.uid &&
        ShopAdminWelcome.shouldRemind(
          shop: shop,
          profileComplete: _isProfileComplete(shop),
        );
    if (!show && !needsRequiredInfo) return;
    await _presentAdminWelcome(rememberChoice: show);
  }

  Future<void> _presentAdminWelcome({required bool rememberChoice}) async {
    if (!mounted ||
        _welcomeVisible ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _welcomeVisible = true;
    try {
      final choice = await showGeneralDialog<ShopAdminWelcomeChoice>(
        context: context,
        barrierDismissible: true,
        barrierLabel: '關閉歡迎引導',
        barrierColor: const Color(0x66000000),
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          return ShopAdminWelcomeDialog(
            onStart: () =>
                Navigator.pop(dialogContext, ShopAdminWelcomeChoice.started),
            onLater: () =>
                Navigator.pop(dialogContext, ShopAdminWelcomeChoice.later),
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
      if (!mounted) return;
      final saved = choice ?? ShopAdminWelcomeChoice.later;
      try {
        if (rememberChoice) {
          await ShopAdminWelcome.remember(
            uid: user.uid,
            shopId: widget.shopId,
            choice: saved,
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('歡迎引導狀態暫時沒有儲存，下次進入會再提醒一次')),
          );
        }
      }
      if (!mounted ||
          saved != ShopAdminWelcomeChoice.started ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final navigationScope =
          _navigationScopeKey.currentWidget as ShopDashboardNavigationScope?;
      if (navigationScope?.desktop == true) {
        await navigationScope!.openEntry('ShopBasicInfoPage');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShopBasicInfoPage(shopId: widget.shopId),
        ),
      );
    } finally {
      _welcomeVisible = false;
    }
  }
}
