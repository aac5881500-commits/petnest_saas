part of 'shop_dashboard_page.dart';

extension _ShopDashboardPagePermissions on _ShopDashboardPageState {
  Future<void> _updateLastActiveAt() async {
    if (InspectionOwnerContext.active) return;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    final doc = await userRef.get();
    final data = doc.data();

    final lastActiveAt = data?['lastActiveAt'];

    if (lastActiveAt is Timestamp) {
      final diff = DateTime.now().difference(lastActiveAt.toDate());

      if (diff.inMinutes < 10) {
        return;
      }
    }

    await userRef.set({
      'lastActiveAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _loadRole() async {
    final shopId = widget.shopId;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      _updateSplitState(() {
        _currentUserRole = null;
        _roleLoaded = true;
      });
      return;
    }

    try {
      await ShopMemberPermissionService.instance.syncOwnerMembershipForShop(
        shopId,
      );
      final memberData = await ShopService.instance.getUserMemberInShop(
        shopId: shopId,
        uid: user.uid,
      );

      if (!mounted ||
          widget.shopId != shopId ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      _updateSplitState(() {
        _currentMemberData = memberData;
        _currentUserRole = memberData?['role']?.toString();
        _roleLoaded = true;
      });
      _workspace.canUseChat = _can(ShopPermissionKeys.manageChat);
      _workspace.bindChat(
        shopId: shopId,
        uid: FirebaseAuth.instance.currentUser?.uid ?? 'anon',
      );
    } catch (_) {
      if (!mounted ||
          widget.shopId != shopId ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      _updateSplitState(() {
        _currentUserRole = null;
        _roleLoaded = true;
      });
    }
  }

  bool _can(String permissionKey) {
    return ShopService.instance.hasPermission(
      _currentMemberData,
      permissionKey,
    );
  }

  bool get _hasAnyDashboardPermission {
    if (_currentUserRole == ShopRoles.owner) return true;

    for (final key in ShopPermissionKeys.all) {
      if (_can(key)) return true;
    }

    return false;
  }

  List<String> _buildVisibleModules({required List<String> enabledModules}) =>
      resolveShopDashboardModules(
        enabledModules: enabledModules,
        role: _currentUserRole,
        can: _can,
      );

  String _moduleLabel(String module) {
    switch (module) {
      case ShopModules.basicInfo:
        return '基本資訊';
      case ShopModules.catHotel:
        return '貓咪旅店';
      case ShopModules.dogHotel:
        return '狗狗旅店';
      case ShopModules.grooming:
        return '美容功能';
      case ShopModules.hospital:
        return '動物醫院';
      case ShopModules.store:
        return '賣場功能';
      case ShopModules.reports:
        return '表格統計';
      case ShopModules.inventory:
        return '庫存管理';
      default:
        return module;
    }
  }

  IconData _moduleIcon(String module) {
    switch (module) {
      case ShopModules.basicInfo:
        return Icons.store;
      case ShopModules.catHotel:
        return FontAwesomeIcons.cat.data;
      case ShopModules.dogHotel:
        return FontAwesomeIcons.dog.data;
      case ShopModules.grooming:
        return Icons.content_cut;
      case ShopModules.hospital:
        return Icons.local_hospital;
      case ShopModules.store:
        return Icons.shopping_bag;
      case ShopModules.reports:
        return Icons.bar_chart;
      case ShopModules.inventory:
        return Icons.inventory_2_outlined;
      default:
        return Icons.dashboard;
    }
  }
}
