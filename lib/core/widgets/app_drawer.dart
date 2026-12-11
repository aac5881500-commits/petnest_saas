import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/member/widgets/member_support_links.dart';
import 'package:petnest_saas/core/services/member_identity.dart';
// 檔案名稱：lib/core/widgets/app_drawer.dart
// 功能說明：店家前台共用左側選單 Drawer：會員資訊、前台功能、後台入口、系統功能

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/account_security_service.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/shop_plan_access.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/core/services/storefront_access.dart';
import 'package:petnest_saas/features/shop/pages/shop_booking_entry_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_dashboard_page.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_embedded_scope.dart';
import 'package:petnest_saas/features/shop/pages/shop_policy_view_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_public_page.dart';
import 'package:petnest_saas/features/booking/pages/my_bookings_page.dart';
import 'package:petnest_saas/features/booking/pages/my_reviews_page.dart';
import 'package:petnest_saas/features/auth/pages/login_page.dart';
import 'package:petnest_saas/features/booking/pages/booking_detail_page.dart';
import 'package:petnest_saas/features/platform/pages/platform_shop_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_faq_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_announcement_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_environment_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_about_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_room_intro_page.dart';
import 'package:petnest_saas/features/shop/pages/storefront/my_store_orders_page.dart';
import 'package:petnest_saas/features/shop/pages/storefront/store_home_page.dart';
import 'package:petnest_saas/core/widgets/member_avatar.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/member/pages/member_page.dart';
import 'package:petnest_saas/features/member/pages/member_point_detail_page.dart';
import 'package:petnest_saas/core/widgets/drawer_point_balance_card.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_customer_chat_page.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.shopId,
    this.shopName = '',
    this.theme = HomeThemeModel.classicDefault,
    this.platformPreview = false,
  });

  final String shopId;
  final String shopName;
  final HomeThemeModel theme;
  final bool platformPreview;

  Color get _orange => theme.primaryColor;
  Color get _brown => theme.textColor;
  Color get _background => theme.backgroundColor;
  Color get _card => theme.cardColor;
  Color get _border => theme.cardBorderColor;

  @override
  Widget build(BuildContext context) {
    final candidate = FirebaseAuth.instance.currentUser;
    final user = isRegisteredMember(candidate) ? candidate : null;

    return Drawer(
      width: (MediaQuery.sizeOf(context).width - 40)
          .clamp(0.0, 360.0)
          .toDouble(),
      backgroundColor: _background,
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context, user)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.list(
                children: [
                  const SizedBox(height: 16),

                  if (!platformPreview && user != null)
                    DrawerPointBalanceCard(
                      shopId: shopId,
                      primaryColor: _orange,
                      textColor: _brown,
                      cardColor: _card,
                      borderColor: _border,
                      onTap: () async {
                        final shopSnapshot = await FirebaseFirestore.instance
                            .collection('shops')
                            .doc(shopId)
                            .get();

                        final shopData = shopSnapshot.data();
                        final shopName = (shopData?['name'] ?? '')
                            .toString()
                            .trim();

                        if (!context.mounted) return;

                        Navigator.pop(context);

                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => MemberPointDetailPage(
                              shopId: shopId,
                              shopName: shopName,
                            ),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 8),

                  if (platformPreview) ...[
                    _sectionTitle('平台巡檢'),
                    _menuItem(
                      icon: Icons.admin_panel_settings,
                      title: '返回平台店家管理',
                      iconColor: theme.primaryColor,
                      textColor: theme.primaryColor,
                      onTap: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PlatformShopManagePage(),
                          ),
                          (route) => false,
                        );
                      },
                    ),
                    _divider(),
                  ],

                  _sectionTitle('會員區'),
                  _menuItem(
                    icon: Icons.person,
                    title: '會員中心',
                    onTap: () {
                      Navigator.pop(context);
                      if (user == null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LoginPage(redirectShopId: shopId),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MemberPage(
                              shopId: shopId,
                              shopName: shopName,
                              fromStorefront: true,
                            ),
                          ),
                        );
                      }
                    },
                  ),

                  if (user != null)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('shops')
                          .doc(shopId)
                          .snapshots(),
                      builder:
                          (
                            BuildContext context,
                            AsyncSnapshot<DocumentSnapshot> snapshot,
                          ) {
                            final Map<String, dynamic>? shop =
                                snapshot.data?.data() as Map<String, dynamic>?;
                            if (!ShopChatService.isEnabled(shop)) {
                              return const SizedBox.shrink();
                            }
                            return _menuItem(
                              icon: Icons.chat_bubble_outline,
                              title: '店家訊息',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  storefrontPageRoute<void>(
                                    context,
                                    builder: (_) => ShopCustomerChatPage(
                                      shopId: shopId,
                                      shopName: (shop?['name'] ?? '')
                                          .toString(),
                                      shopLogoUrl: (shop?['logoUrl'] ?? '')
                                          .toString(),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                    ),

                  _menuItem(
                    icon: Icons.rate_review_outlined,
                    title: '我的評價',
                    onTap: () {
                      Navigator.pop(context);

                      Navigator.push(
                        context,
                        storefrontPageRoute(
                          context,
                          builder: (_) => const MyReviewsPage(),
                        ),
                      );
                    },
                  ),

                  _menuItem(
                    icon: Icons.receipt_long,
                    title: '我的訂單',
                    onTap: () {
                      Navigator.pop(context);

                      Navigator.push(
                        context,
                        storefrontPageRoute(
                          context,
                          builder: (_) => MyBookingsPage(returnShopId: shopId),
                        ),
                      );
                    },
                  ),
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('shops')
                        .doc(shopId)
                        .snapshots(),
                    builder:
                        (
                          BuildContext context,
                          AsyncSnapshot<DocumentSnapshot> snapshot,
                        ) {
                          final Map<String, dynamic>? liveShop =
                              snapshot.data?.data() as Map<String, dynamic>?;
                          if (!StorefrontAccess.isModuleEnabled(liveShop)) {
                            return const SizedBox.shrink();
                          }
                          return _menuItem(
                            icon: Icons.shopping_bag_outlined,
                            title: '我的商城訂單',
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                storefrontPageRoute<void>(
                                  context,
                                  builder: (_) => MyStoreOrdersPage(
                                    shopId: shopId,
                                    theme: theme,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                  ),

                  if (user != null) _latestBookingCard(context, user.uid),

                  _divider(),
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('shops')
                        .doc(shopId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final shop =
                          snapshot.data?.data() as Map<String, dynamic>?;

                      final plan = ShopPlanAccess.effectivePlan(shop);
                      final paidUntil = shop?['paidUntil'];

                      bool isPaidActive = false;

                      if (paidUntil is Timestamp) {
                        isPaidActive = paidUntil.toDate().isAfter(
                          DateTime.now(),
                        );
                      }

                      final isFreeMode = plan == 'free' || !isPaidActive;

                      if (isFreeMode) {
                        return const SizedBox.shrink();
                      }

                      return ExpansionTile(
                        initiallyExpanded: false,
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        leading: Icon(Icons.pets, color: _orange, size: 18),
                        title: Text(
                          '店家功能',
                          style: TextStyle(
                            color: _brown,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        children: [
                          _menuItem(
                            icon: Icons.calendar_month,
                            title: '我要預約',
                            onTap: () => _goBooking(context),
                          ),
                          if (StorefrontAccess.isModuleEnabled(shop))
                            _menuItem(
                              icon: Icons.storefront_outlined,
                              title: '寵物賣場',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  storefrontPageRoute<void>(
                                    context,
                                    builder: (_) => StoreHomePage(
                                      shopId: shopId,
                                      shop: shop ?? const <String, dynamic>{},
                                      theme: theme,
                                    ),
                                  ),
                                );
                              },
                            ),
                          _menuItem(
                            icon: Icons.home,
                            title: '環境介紹',
                            onTap: () {
                              Navigator.pop(context);

                              Navigator.push(
                                context,
                                storefrontPageRoute(
                                  context,
                                  builder: (_) => ShopEnvironmentPage(
                                    shopId: shopId,
                                    theme: theme,
                                  ),
                                ),
                              );
                            },
                          ),
                          _menuItem(
                            icon: Icons.bed,
                            title: '房間介紹',
                            onTap: () {
                              Navigator.pop(context);

                              Navigator.push(
                                context,
                                storefrontPageRoute(
                                  context,
                                  builder: (_) => ShopRoomIntroPage(
                                    shopId: shopId,
                                    theme: theme,
                                  ),
                                ),
                              );
                            },
                          ),
                          _menuItem(
                            icon: Icons.description,
                            title: '入住須知',
                            onTap: () {
                              Navigator.pop(context);

                              Navigator.push(
                                context,
                                storefrontPageRoute(
                                  context,
                                  builder: (_) => ShopPolicyViewPage(
                                    shopId: shopId,
                                    theme: theme,
                                    readOnly: true,
                                  ),
                                ),
                              );
                            },
                          ),
                          _menuItem(
                            icon: Icons.favorite,
                            title: '關於我們',
                            onTap: () {
                              Navigator.pop(context);

                              Navigator.push(
                                context,
                                storefrontPageRoute(
                                  context,
                                  builder: (_) => ShopAboutPage(
                                    shopId: shopId,
                                    theme: theme,
                                  ),
                                ),
                              );
                            },
                          ),
                          if (shop?['showAnnouncementSection'] != false)
                            _menuItem(
                              icon: Icons.campaign_outlined,
                              title: '最新公告',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  storefrontPageRoute(
                                    context,
                                    builder: (_) => ShopAnnouncementPage(
                                      shopId: shopId,
                                      theme: theme,
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (shop?['showFaqSection'] != false)
                            _menuItem(
                              icon: Icons.help_outline,
                              title: '常見問題',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  storefrontPageRoute(
                                    context,
                                    builder: (_) => ShopFaqPage(
                                      shopId: shopId,
                                      theme: theme,
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),

                  _divider(),

                  if (user != null)
                    FutureBuilder<Map<String, dynamic>?>(
                      future: ShopService.instance.getUserMemberInShop(
                        shopId: shopId,
                        uid: user.uid,
                      ),
                      builder: (context, snapshot) {
                        final memberData = snapshot.data;

                        if (memberData == null) {
                          return const SizedBox();
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!ShopDashboardEmbeddedScope.isEmbeddedInShopDashboard(
                              context,
                            )) ...<Widget>[
                              _sectionTitle('系統'),
                              _menuItem(
                                icon: Icons.home_work_outlined,
                                title: '回平台首頁',
                                onTap: () {
                                  openCustomerPlatformHome(context);
                                },
                              ),
                              _menuItem(
                                icon: Icons.desktop_windows,
                                title: '回後台',
                                onTap: () {
                                  if (ShopDashboardEmbeddedScope.tryExitToDashboard(
                                    context,
                                  )) {
                                    return;
                                  }
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ShopDashboardPage(shopId: shopId),
                                    ),
                                    (route) => false,
                                  );
                                },
                              ),
                              _divider(),
                            ],
                          ],
                        );
                      },
                    ),

                  if (user != null && !user.isAnonymous)
                    _menuItem(
                      icon: Icons.shield_outlined,
                      title: '帳號安全與緊急鎖定',
                      onTap: () {
                        Navigator.pop(context);
                        AccountSecurityService.instance.openPanel();
                      },
                    ),
                  if (user != null)
                    _menuItem(
                      icon: Icons.logout,
                      title: '登出',
                      iconColor: ShopFrontendTheme.errorColor,
                      textColor: ShopFrontendTheme.errorColor,
                      showArrow: false,
                      onTap: () async {
                        await AccountSecurityService.instance.leave();
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                ],
              ),
            ),

            SliverToBoxAdapter(child: _buildFooter()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, User? user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_orange.withValues(alpha: 0.12), _card],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: user == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: _orange.withValues(alpha: 0.16),
                  child: Icon(Icons.pets, color: _orange, size: 34),
                ),
                const SizedBox(height: 14),
                Text(
                  '尚未登入',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _brown,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '登入後可查看訂單與寵物資料',
                  style: TextStyle(color: _brown.withValues(alpha: 0.65)),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.buttonBackgroundColor,
                      foregroundColor: theme.buttonForegroundColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LoginPage(redirectShopId: shopId),
                        ),
                      );
                    },
                    child: const Text('登入 / 註冊'),
                  ),
                ),
              ],
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user_profiles')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>?;
                final name = data?['name'] ?? '';
                final phone = data?['phone'] ?? '';

                return Stack(
                  children: [
                    Row(
                      children: [
                        MemberAvatar(
                          imageUrl: resolveMemberAvatarUrl(
                            customAvatarUrl: (data?['avatarUrl'] ?? '')
                                .toString(),
                            authPhotoUrl: user.photoURL,
                          ),
                          size: 52,
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.isNotEmpty ? name : '會員',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: _brown,
                                ),
                              ),

                              const SizedBox(height: 5),

                              if (phone.toString().isNotEmpty)
                                Text(
                                  phone,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _brown.withValues(alpha: 0.85),
                                  ),
                                ),

                              const SizedBox(height: 4),

                              Text(
                                user.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _brown.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        icon: const Icon(Icons.home_rounded),
                        color: _orange,
                        tooltip: '回首頁',
                        onPressed: () {
                          Navigator.pop(context);

                          Navigator.pushReplacement(
                            context,
                            storefrontPageRoute(
                              context,
                              builder: (_) => ShopPublicPage(shopId: shopId),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Icon(Icons.pets, color: _orange, size: 18),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: _brown,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    bool showArrow = true,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: iconColor ?? _orange, size: 24),
      title: Text(
        title,
        style: TextStyle(
          color: textColor ?? _brown,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: showArrow
          ? Icon(Icons.chevron_right, color: _brown.withValues(alpha: 0.45))
          : null,
      onTap: onTap,
    );
  }

  Widget _latestBookingCard(BuildContext context, String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('shopId', isEqualTo: shopId)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            margin: const EdgeInsets.only(top: 6, bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _border),
            ),
            child: Text(
              '目前沒有最新訂單',
              style: TextStyle(
                fontSize: 13,
                color: _brown.withValues(alpha: 0.6),
              ),
            ),
          );
        }

        final doc = snapshot.data!.docs.first;

        final data = doc.data() as Map<String, dynamic>;

        final customerUnreadMessageCount =
            (data['customerUnreadMessageCount'] ?? 0) as int;

        String status = BookingPaymentStatus.latestOrderStatusLabel(data);

        final roomTypeName = data['roomTypeName'] ?? '未指定房型';

        final shopName = (data['shopName'] ?? '').toString();

        final roomName = data['roomName'] ?? data['roomNumber'] ?? '';

        final roomImages = data['roomImages'] ?? [];

        String? roomImage;

        if (roomImages is List && roomImages.isNotEmpty) {
          final firstImage = roomImages.first;

          if (firstImage != null && firstImage.toString().isNotEmpty) {
            roomImage = firstImage.toString();
          }
        }

        final totalPrice = (data['totalPrice'] ?? 0).toInt();

        final paymentMethod = (data['paymentMethod'] ?? '').toString();

        final paymentMethodText = paymentMethod == 'transfer' ? '銀行轉帳' : '現場付款';

        final depositAmount = (data['depositAmount'] ?? 0).toInt();

        final depositExpireText = _formatDateTime(data['depositExpireAt']);

        final hasDeposit = depositAmount > 0;

        final canShowDepositExpire =
            BookingPaymentStatus.showPaymentDeadline(data) &&
            hasDeposit &&
            depositExpireText.isNotEmpty &&
            status != '已確認' &&
            status != '已入住' &&
            status != '已完成' &&
            status != '已取消';

        final startDate = _formatDate(data['startDate']);

        final endDate = _formatDate(data['endDate']);

        final nights = data['nights'] ?? 1;

        Color statusColor = _orange;
        if (status == '已完成') {
          statusColor = ShopFrontendTheme.successColor;
        } else if (status == '已取消') {
          statusColor = ShopFrontendTheme.errorColor;
        } else if (status == '已入住') {
          statusColor = theme.primaryColor;
        }

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              storefrontPageRoute(
                context,
                builder: (_) => BookingDetailPage(docId: doc.id, data: data),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(top: 8, bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_orange.withValues(alpha: 0.08), _card],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _border),
              boxShadow: [
                BoxShadow(
                  color: _orange.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '最新訂單',
                      style: TextStyle(
                        color: _orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    const Spacer(),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: _orange.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _border),
                        image: roomImage != null
                            ? DecorationImage(
                                image: NetworkImage(roomImage),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: roomImage == null
                          ? Icon(
                              Icons.home_work_rounded,
                              color: _brown.withValues(alpha: 0.3),
                              size: 34,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (shopName.isNotEmpty)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.storefront,
                                      size: 14,
                                      color: _orange,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        shopName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _orange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                              const SizedBox(height: 4),

                              Text(
                                '$roomTypeName $roomName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _brown,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                size: 17,
                                color: _brown.withValues(alpha: 0.55),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '$startDate - $endDate ($nights晚)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _brown.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 6),

                          Row(
                            children: [
                              Icon(
                                Icons.payments_outlined,
                                size: 17,
                                color: _brown.withValues(alpha: 0.55),
                              ),
                              const SizedBox(width: 6),

                              Text(
                                'NT\$ $totalPrice',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _brown,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.primaryColor.withValues(
                                    alpha: .12,
                                  ),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  paymentMethodText,
                                  style: TextStyle(
                                    color: theme.textColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),

                              if (hasDeposit)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _orange.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    BookingPaymentStatus.isDaycare(data) &&
                                            BookingPaymentStatus.isDepositConfirmed(
                                              data,
                                            )
                                        ? BookingPaymentStatus.depositPaidSummary(
                                            data,
                                          )
                                        : '訂金 NT\$ $depositAmount',
                                    style: TextStyle(
                                      color: _orange,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),

                              if (customerUnreadMessageCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ShopFrontendTheme.successSoft,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    '💬 店家回覆 $customerUnreadMessageCount',
                                    style: TextStyle(
                                      color: ShopFrontendTheme.successColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          if (canShowDepositExpire) ...[
                            const SizedBox(height: 8),

                            Text(
                              '付款期限：$depositExpireText',
                              style: const TextStyle(
                                fontSize: 12,
                                color: ShopFrontendTheme.errorColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Container(height: 1, color: _border),
                const SizedBox(height: 12),

                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      storefrontPageRoute(
                        context,
                        builder: (_) => MyBookingsPage(returnShopId: shopId),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        '查看全部訂單',
                        style: TextStyle(
                          color: _orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.chevron_right, color: _orange),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return '未設定';

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is String) {
      date = DateTime.tryParse(value);
    }

    if (date == null) return '未設定';

    return '${date.month}/${date.day}';
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Divider(color: _border, thickness: 1),
    );
  }

  String _formatDateTime(dynamic value) {
    if (value == null) return '';

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return '';

    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');

    return '$y-$m-$d $hh:$mm';
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      child: Row(
        children: [
          Icon(Icons.pets, color: _orange, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PetNest 寵物旅社',
                  style: TextStyle(
                    color: _brown,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '用心・專業・愛護每一位毛孩 ❤',
                  style: TextStyle(
                    color: _brown.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _goBooking(BuildContext context) async {
    Navigator.pop(context);

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LoginPage(redirectShopId: shopId)),
      );
      return;
    }

    Navigator.push(
      context,
      storefrontPageRoute(
        context,
        builder: (_) => ShopBookingEntryPage(shopId: shopId, theme: theme),
      ),
    );
  }
}
