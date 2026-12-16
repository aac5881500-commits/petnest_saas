import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/features/member/widgets/member_support_links.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';
import 'package:petnest_saas/features/shop/pages/shop_dashboard_page.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_embedded_scope.dart';

class ShopFrontendPlatformMenu extends StatelessWidget {
  const ShopFrontendPlatformMenu({
    super.key,
    required this.shopId,
    required this.shop,
    this.enabled = true,
  });

  final String shopId;
  final Map<String, dynamic> shop;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const CustomerPlatformMenu(enabled: false);
    final embedded = ShopDashboardEmbeddedScope.maybeOf(context);
    if (embedded?.embeddedInShopDashboard == true &&
        embedded?.onExitEmbedded != null) {
      return CustomerPlatformMenu(
        onReturnToDashboard: () =>
            ShopDashboardEmbeddedScope.tryExitToDashboard(context),
      );
    }
    return StreamBuilder<User?>(
      initialData: FirebaseAuth.instance.currentUser,
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null || user.isAnonymous) {
          return const CustomerPlatformMenu();
        }
        return _ShopMemberMenu(
          key: ValueKey((shopId, user.uid, shop['ownerUid'])),
          shopId: shopId,
          uid: user.uid,
          isOwner: shop['ownerUid'] == user.uid,
        );
      },
    );
  }
}

class _ShopMemberMenu extends StatefulWidget {
  const _ShopMemberMenu({
    super.key,
    required this.shopId,
    required this.uid,
    required this.isOwner,
  });

  final String shopId;
  final String uid;
  final bool isOwner;

  @override
  State<_ShopMemberMenu> createState() => _ShopMemberMenuState();
}

class _ShopMemberMenuState extends State<_ShopMemberMenu> {
  late final Future<bool> _canOpen = _loadAccess();

  Future<bool> _loadAccess() async {
    if (widget.isOwner) return true;
    final member = await ShopService.instance.getUserMemberInShop(
      shopId: widget.shopId,
      uid: widget.uid,
    );
    final status = member?['status'];
    return (status == null || status == 'active') &&
        shopMemberCanOpenAdmin(member?['role']?.toString());
  }

  void _openDashboard() {
    if (FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    if (ShopDashboardEmbeddedScope.tryExitToDashboard(context)) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => ShopDashboardPage(shopId: widget.shopId),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _canOpen,
    builder: (context, snapshot) => CustomerPlatformMenu(
      enabled:
          widget.isOwner || snapshot.connectionState == ConnectionState.done,
      onReturnToDashboard: widget.isOwner || snapshot.data == true
          ? _openDashboard
          : null,
    ),
  );
}
