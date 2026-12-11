part of 'room_dashboard_page.dart';

extension _RoomDashboardPagePermissions on _RoomDashboardPageState {
  Future<void> _checkPermission() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _updateSplitState(() {
        _loadingPermission = false;
        _hasPermission = false;
      });
      return;
    }
    final Map<String, dynamic>? memberData = await ShopService.instance
        .getUserMemberInShop(shopId: widget.shopId, uid: user.uid);
    final bool hasPermission = ShopService.instance.hasPermission(
      memberData,
      ShopPermissionKeys.manageRoomDashboard,
    );
    bool canManageCameras = ShopService.instance.hasPermission(
      memberData,
      ShopPermissionKeys.manageDevices,
    );
    if (!canManageCameras && user.uid.isNotEmpty) {
      try {
        final Map<String, dynamic>? shop = await ShopService.instance.getShop(
          widget.shopId,
        );
        canManageCameras = (shop?['ownerUid'] ?? '').toString() == user.uid;
      } catch (_) {
        canManageCameras = false;
      }
    }
    if (!mounted) {
      return;
    }
    _updateSplitState(() {
      _loadingPermission = false;
      _hasPermission = hasPermission;
      _canFillDailyCare = ShopService.instance.hasPermission(
        memberData,
        ShopPermissionKeys.manageRoomDashboard,
      );
      _canManageCameras = canManageCameras;
      _canManageCare = ShopService.instance.hasPermission(
        memberData,
        ShopPermissionKeys.manageBookings,
      );
      _canManageDaycare = ShopService.instance.hasPermission(
        memberData,
        ShopPermissionKeys.manageDaycareBookings,
      );
    });
  }
}
