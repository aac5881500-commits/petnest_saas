import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/booking/widgets/pre_arrival_shortcut_cards.dart';
import 'package:petnest_saas/core/services/member_identity.dart';
import 'package:petnest_saas/features/shop/widgets/shop_entry_access_error.dart';
import 'dart:async';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_platform_menu.dart';
import 'package:petnest_saas/core/services/shop_intro_content_status.dart';
// 檔案名稱：lib/features/shop/pages/shop_public_page.dart
// 功能說明：前台店家家頁（完整版 + Drawer版 + 修正錯誤）

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/debug/chat_error_probe.dart';
import 'package:petnest_saas/core/models/home_banner_display.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/modern_banner_frame_setting.dart';
import 'package:petnest_saas/core/models/store_banner_model.dart';
import 'package:petnest_saas/core/services/home_banner_navigation.dart';
import 'package:petnest_saas/core/services/home_banner_service.dart';
import 'package:petnest_saas/core/services/shop_plan_access.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/features/shop/pages/shop_booking_entry_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petnest_saas/features/shop/pages/shop_policy_view_page.dart';
import 'package:petnest_saas/core/widgets/app_drawer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:petnest_saas/features/shop/widgets/shop_app_backdrop.dart';
import 'package:petnest_saas/features/shop/widgets/shop_template_feature_card.dart';
import 'package:petnest_saas/features/shop/pages/shop_room_intro_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_environment_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_about_page.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:petnest_saas/features/shop/pages/shop_announcement_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petnest_saas/features/shop/pages/shop_faq_page.dart';
import 'package:petnest_saas/features/platform/pages/platform_shop_list_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_review_list_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_public_modern_page.dart';
import 'package:petnest_saas/features/shop/widgets/floating_contact_button.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_banner_view.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_embedded_scope.dart';

class ShopPublicPage extends StatefulWidget {
  const ShopPublicPage({
    super.key,
    required this.shopId,
    this.platformPreview = false,
    this.embeddedInDashboard = false,
    this.onExitEmbedded,
  });

  final String shopId;
  final bool platformPreview;
  final bool embeddedInDashboard;
  final VoidCallback? onExitEmbedded;
  @override
  State<ShopPublicPage> createState() => _ShopPublicPageState();
}

class _ShopPublicPageState extends State<ShopPublicPage> {
  int _currentIndex = 0;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _noticesSub, _faqSub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _introNotices = [];
  bool _introFaq = false;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _visibleReviewsStream;
  @override
  void initState() {
    super.initState();
    _bindIntro();
  }

  @override
  void didUpdateWidget(covariant ShopPublicPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId != widget.shopId) {
      _introNotices = [];
      _introFaq = false;
      _bindIntro();
    }
  }

  void _bindIntro() {
    _noticesSub?.cancel();
    _faqSub?.cancel();
    final id = widget.shopId;
    final shop = FirebaseFirestore.instance.collection('shops').doc(id);
    _visibleReviewsStream = FirebaseFirestore.instance
        .collection('reviews')
        .where('shopId', isEqualTo: id)
        .where('status', isEqualTo: 'visible')
        .snapshots();
    _noticesSub = shop
        .collection('announcements')
        .where('isPublished', isEqualTo: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted || widget.shopId != id) return;
            setState(
              () => _introNotices = snapshot.docs
                  .where(
                    (doc) =>
                        ShopIntroContent.entries([doc.data()], faq: false) ==
                        ShopIntroContentStatus.configured,
                  )
                  .toList(),
            );
          },
          onError: (Object _) {
            if (mounted && widget.shopId == id) {
              setState(() => _introNotices = []);
            }
          },
        );
    _faqSub = shop
        .collection('faqs')
        .where('isPublished', isEqualTo: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted || widget.shopId != id) return;
            setState(
              () => _introFaq =
                  ShopIntroContent.entries(
                    snapshot.docs.map((doc) => doc.data()),
                    faq: true,
                  ) ==
                  ShopIntroContentStatus.configured,
            );
          },
          onError: (Object _) {
            if (mounted && widget.shopId == id) {
              setState(() => _introFaq = false);
            }
          },
        );
  }

  @override
  void dispose() {
    _noticesSub?.cancel();
    _faqSub?.cancel();
    super.dispose();
  }

  bool _showShopInfo = false;

  Future<void> _openUrl(String url) async {
    if (url.isEmpty) return;

    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callPhone(String phone) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty) return;

    final uri = Uri.parse('tel:$cleanPhone');
    await launchUrl(uri);
  }

  Future<void> _openMap(String address) async {
    final cleanAddress = address.trim();
    if (cleanAddress.isEmpty) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(cleanAddress)}',
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = StreamBuilder<Map<String, dynamic>?>(
      stream: ShopService.instance.streamShop(widget.shopId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return ShopEntryAccessError(
            error: snapshot.error,
            onRetry: () => setState(() {}),
          );
        }

        final shop = snapshot.data;
        if (shop == null) {
          return const Scaffold(body: Center(child: Text('找不到店家')));
        }

        final accountStatus = (shop['accountStatus'] ?? 'normal').toString();
        final shopStatus = (shop['status'] ?? 'active').toString();

        if (accountStatus == 'suspended' || shopStatus == 'suspended') {
          final colors = ShopFrontendTheme.fromShop(shop);
          return Scaffold(
            backgroundColor: colors.pageBackgroundColor,
            appBar: AppBar(
              title: const Text('店家暫停服務'),
              backgroundColor: colors.pageBackgroundColor,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.cardColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: ShopFrontendTheme.errorSoft),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.block,
                        size: 64,
                        color: ShopFrontendTheme.errorColor,
                      ),
                      SizedBox(height: 18),
                      Text(
                        '店家暫停服務',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        '此店家目前已停止使用平台服務。\n你可以前往平台探索其他優質店家。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.5,
                          color: colors.subtitleColor,
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.search),
                          label: const Text('探索其他店家'),
                          onPressed: () {
                            if (ShopDashboardEmbeddedScope.isEmbeddedInShopDashboard(
                              context,
                            )) {
                              return;
                            }
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PlatformShopListPage(),
                              ),
                              (route) => false,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final rawHomeAppearance = shop['homeAppearance'];

        final homeAppearance = rawHomeAppearance is Map
            ? Map<String, dynamic>.from(rawHomeAppearance)
            : <String, dynamic>{};

        final layout = (homeAppearance['layout'] ?? 'classic').toString();

        if (layout == 'modern') {
          return ShopPublicModernPage(
            key: ValueKey(widget.shopId),
            shopId: widget.shopId,
            platformPreview: widget.platformPreview,
          );
        }

        final rawClassicAppearance = homeAppearance['classic'];

        final classicAppearance = rawClassicAppearance is Map
            ? Map<String, dynamic>.from(rawClassicAppearance)
            : <String, dynamic>{};

        final classicTheme = HomeThemeModel.fromClassicSettings(
          rawData: classicAppearance.isNotEmpty
              ? classicAppearance
              : homeAppearance,
        );

        final externalLinksEnabled = shop['externalLinksEnabled'] != false;
        final plan = ShopPlanAccess.effectivePlan(shop);
        final paidUntil = shop['paidUntil'];

        bool isPaidActive = false;

        if (paidUntil is Timestamp) {
          isPaidActive = paidUntil.toDate().isAfter(DateTime.now());
        }

        final isFreeMode = plan == 'free' || !isPaidActive;

        /// 🔥 Banner（與商城共用 StoreBannerView）
        final List<StoreBannerModel> banners = HomeBannerService.instance
            .parseEnabledFrontBanners(shop);
        final ModernBannerFrameSetting homeBannerFrame =
            ModernBannerFrameSetting.fromShop(shop);
        final int bannerIndex = banners.isEmpty
            ? 0
            : _currentIndex.clamp(0, banners.length - 1);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || banners.isEmpty) return;
          final List<int> indexes = <int>{
            bannerIndex,
            (bannerIndex - 1 + banners.length) % banners.length,
            (bannerIndex + 1) % banners.length,
          }.toList();
          for (final int i in indexes) {
            final StoreBannerModel banner = banners[i];
            final String url = banner.frontImageUrl;
            if (url.isEmpty) continue;
            precacheImage(NetworkImage(url), context).catchError((
              Object e,
              StackTrace st,
            ) {
              print('[ShopPublicPage] precache FAILED url=$url');
              ChatErrorProbe.dump('ShopPublicPage precache', e, st);
            });
          }
        });

        /// 🔥 正確：只保留一個 Scaffold
        final storefront = Scaffold(
          backgroundColor: classicTheme.backgroundColor,

          drawer: AppDrawer(
            shopId: widget.shopId,
            shopName: (shop['name'] ?? '').toString(),
            theme: classicTheme,
            platformPreview: widget.platformPreview,
          ),

          appBar: AppBar(
            backgroundColor: classicTheme.backgroundColor,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: widget.platformPreview
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: '返回店家管理',
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  )
                : Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: () {
                        Scaffold.of(context).openDrawer();
                      },
                    ),
                  ),
            title: Column(
              children: [
                Text(
                  shop['name'] ?? '店家',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: classicTheme.textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '🐾 讓每一隻貓咪都有溫暖的家 🐾',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: classicTheme.textColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            centerTitle: true,
            actions: [
              ShopFrontendPlatformMenu(
                shopId: widget.shopId,
                shop: shop,
                enabled: !widget.platformPreview,
              ),
            ],
          ),

          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: ShopAppBackdrop(theme: classicTheme)),
              Column(
                children: [
                  /// 🔥 上半部
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            /// 🔥 Banner（Stack版本，100%正常）
                            if (banners.isNotEmpty)
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 960,
                                  ),
                                  child: Padding(
                                    padding: HomeBannerDisplay.outerPadding(
                                      homeBannerFrame.widthPreset,
                                    ),
                                    child: AspectRatio(
                                      aspectRatio:
                                          HomeBannerDisplay.aspectRatio,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            GestureDetector(
                                              behavior:
                                                  HitTestBehavior.translucent,
                                              onHorizontalDragEnd: (details) {
                                                if (banners.length <= 1) return;

                                                final velocity =
                                                    details.primaryVelocity ??
                                                    0;

                                                if (velocity < -120) {
                                                  setState(() {
                                                    _currentIndex =
                                                        bannerIndex ==
                                                            banners.length - 1
                                                        ? 0
                                                        : bannerIndex + 1;
                                                  });
                                                }

                                                if (velocity > 120) {
                                                  setState(() {
                                                    _currentIndex =
                                                        bannerIndex == 0
                                                        ? banners.length - 1
                                                        : bannerIndex - 1;
                                                  });
                                                }
                                              },
                                              child: StoreBannerView(
                                                banner: banners[bannerIndex],
                                                theme: classicTheme,
                                                scope: PetNestBannerScope.home,
                                                borderRadius: 0,
                                                onTap:
                                                    banners[bannerIndex]
                                                        .hasNavigableAction
                                                    ? () {
                                                        HomeBannerNavigation.open(
                                                          context: context,
                                                          shopId: widget.shopId,
                                                          shop: shop,
                                                          theme: classicTheme,
                                                          banner:
                                                              banners[bannerIndex],
                                                        );
                                                      }
                                                    : null,
                                              ),
                                            ),
                                            if (banners.length > 1)
                                              Positioned(
                                                top: 12,
                                                right: 12,
                                                child: IgnorePointer(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.45,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '${bannerIndex + 1} / ${banners.length}',
                                                      style: const TextStyle(
                                                        color: ShopFrontendTheme
                                                            .onPhoto,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            if (!widget.platformPreview &&
                                !widget.embeddedInDashboard)
                              PreArrivalShortcutCards(
                                shopId: widget.shopId,
                                theme: classicTheme,
                              ),
                            if (banners.isNotEmpty) const SizedBox(height: 20),

                            if (isFreeMode) ...[
                              _buildFreeModeNoticeCard(shop, classicTheme),
                            ] else ...[
                              /// 🔥 貓咪旅館主服務卡
                              _buildMainServiceButton(
                                theme: classicTheme,
                                icon: Icons.pets,
                                title: '貓咪旅館',
                                subtitle: '安心住宿・房型介紹・入住須知',
                                actionText: '我要預約',
                                onTap: () async {
                                  final user =
                                      FirebaseAuth.instance.currentUser;

                                  if (!isRegisteredMember(user)) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('請先登入')),
                                    );
                                    return;
                                  }

                                  if (!mounted) return;

                                  Navigator.push(
                                    context,
                                    storefrontPageRoute(
                                      context,
                                      shopId: widget.shopId,
                                      home: classicTheme,
                                      builder: (_) => ShopBookingEntryPage(
                                        shopId: widget.shopId,
                                        theme: classicTheme,
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 14),

                              if (shop['showAnnouncementSection'] != false &&
                                  _introNotices.isNotEmpty) ...[
                                _buildNoticePreviewCard(
                                  theme: classicTheme,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      storefrontPageRoute(
                                        context,
                                        shopId: widget.shopId,
                                        home: classicTheme,
                                        builder: (_) => ShopAnnouncementPage(
                                          shopId: widget.shopId,
                                          theme: classicTheme,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 18),
                              ] else
                                const SizedBox(height: 4),

                              ShopSectionTitle(
                                icon: Icons.pets,
                                title: '住宿服務',
                                theme: classicTheme,
                              ),

                              const SizedBox(height: 12),

                              StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>
                              >(
                                stream: _visibleReviewsStream,
                                builder: (context, snapshot) {
                                  final reviewDocs = snapshot.data?.docs ?? [];
                                  final total = reviewDocs.fold<double>(
                                    0,
                                    (ratingTotal, doc) =>
                                        ratingTotal +
                                        ((doc.data()['rating'] ?? 0) as num)
                                            .toDouble(),
                                  );
                                  return GridView.count(
                                    crossAxisCount: 2,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 2.15,
                                    children: [
                                      ShopTemplateFeatureCard(
                                        icon: Icons.home,
                                        theme: classicTheme,
                                        title: '環境介紹',
                                        subtitle: '住宿空間・安心設備',
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            storefrontPageRoute(
                                              context,
                                              shopId: widget.shopId,
                                              home: classicTheme,
                                              builder: (_) =>
                                                  ShopEnvironmentPage(
                                                    shopId: widget.shopId,
                                                    theme: classicTheme,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      ShopTemplateFeatureCard(
                                        icon: Icons.bed,
                                        theme: classicTheme,
                                        title: '房間介紹',
                                        subtitle: '多種房型・專屬選擇',
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            storefrontPageRoute(
                                              context,
                                              shopId: widget.shopId,
                                              home: classicTheme,
                                              builder: (_) => ShopRoomIntroPage(
                                                shopId: widget.shopId,
                                                theme: classicTheme,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      ShopTemplateFeatureCard(
                                        icon: Icons.info,
                                        theme: classicTheme,
                                        title: '入住須知',
                                        subtitle: '入住條件・注意事項',
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            storefrontPageRoute(
                                              context,
                                              shopId: widget.shopId,
                                              home: classicTheme,
                                              builder: (_) =>
                                                  ShopPolicyViewPage(
                                                    shopId: widget.shopId,
                                                    theme: classicTheme,
                                                    readOnly: true,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      if (shop['showCameraSection'] != false)
                                        ShopTemplateFeatureCard(
                                          theme: classicTheme,
                                          icon: Icons.videocam,
                                          title: '觀看攝影機',
                                          subtitle: '即時查看毛孩狀況',
                                          onTap: () {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text('攝影機功能將於後續版本提供'),
                                              ),
                                            );
                                          },
                                        ),
                                      if (ShopIntroContent.about(shop))
                                        ShopTemplateFeatureCard(
                                          theme: classicTheme,
                                          icon: Icons.favorite,
                                          title: '關於我們',
                                          subtitle: '品牌理念・店家故事',
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              storefrontPageRoute(
                                                context,
                                                shopId: widget.shopId,
                                                home: classicTheme,
                                                builder: (_) => ShopAboutPage(
                                                  shopId: widget.shopId,
                                                  theme: classicTheme,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      if (reviewDocs.isNotEmpty)
                                        ShopTemplateFeatureCard(
                                          theme: classicTheme,
                                          icon: Icons.star,
                                          title: '評價專區',
                                          subtitle:
                                              '⭐ ${(total / reviewDocs.length).toStringAsFixed(1)}（${reviewDocs.length}）・查看全部評價',
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              storefrontPageRoute(
                                                context,
                                                shopId: widget.shopId,
                                                home: classicTheme,
                                                builder: (_) =>
                                                    ShopReviewListPage(
                                                      shopId: widget.shopId,
                                                      theme: classicTheme,
                                                    ),
                                              ),
                                            );
                                          },
                                        ),
                                      if (shop['showFaqSection'] != false &&
                                          _introFaq)
                                        ShopTemplateFeatureCard(
                                          theme: classicTheme,
                                          icon: Icons.help,
                                          title: '常見問題',
                                          subtitle: '常見疑問・快速解答',
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              storefrontPageRoute(
                                                context,
                                                shopId: widget.shopId,
                                                home: classicTheme,
                                                builder: (_) => ShopFaqPage(
                                                  shopId: widget.shopId,
                                                  theme: classicTheme,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                            if (ShopChatService.isFloatingEnabled(shop))
                              const SizedBox(height: 80),
                          ],
                        ),
                        FloatingContactButton(
                          shop: shop,
                          shopId: widget.shopId,
                          bottomBarHeight: 0,
                        ),
                      ],
                    ),
                  ),

                  /// 🔥 固定底部
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    decoration: BoxDecoration(
                      color: classicTheme.cardColor,
                      boxShadow: [
                        BoxShadow(
                          color: classicTheme.textColor.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              _showShopInfo = !_showShopInfo;
                            });
                          },
                          child: Row(
                            children: [
                              Text(
                                '店家資訊',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: classicTheme.textColor,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                _showShopInfo
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: classicTheme.primaryColor,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),
                        if (_showShopInfo) ...[
                          _buildInfoRow(
                            Icons.access_time,
                            '營業時間',
                            shop['businessHours'] ?? '',
                            theme: classicTheme,
                          ),
                          GestureDetector(
                            onTap: externalLinksEnabled
                                ? () => _callPhone(shop['phone'] ?? '')
                                : null,
                            child: _buildInfoRow(
                              Icons.phone,
                              '電話',
                              shop['phone'] ?? '',
                              theme: classicTheme,
                            ),
                          ),
                          GestureDetector(
                            onTap: externalLinksEnabled
                                ? () => _openMap(
                                    '${shop['city'] ?? ''}${shop['district'] ?? ''}${shop['address'] ?? ''}',
                                  )
                                : null,
                            child: _buildInfoRow(
                              Icons.location_on,
                              '地址',
                              '${shop['city'] ?? ''}${shop['district'] ?? ''}${shop['address'] ?? ''}',
                              theme: classicTheme,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Row(
                            children: [
                              if ((shop['licenseNumber'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                Expanded(
                                  child: _buildInfoRow(
                                    Icons.pets,
                                    '字號',
                                    shop['licenseNumber'] ?? '',
                                    theme: classicTheme,
                                  ),
                                ),

                              if (shop['showTaxId'] == true &&
                                  (shop['taxId'] ?? '').toString().isNotEmpty)
                                Expanded(
                                  child: _buildInfoRow(
                                    Icons.receipt,
                                    '統編',
                                    shop['taxId'] ?? '',
                                    theme: classicTheme,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),

                        if (externalLinksEnabled && !isFreeMode)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildSocialButton(
                                icon: FontAwesomeIcons.instagram,
                                url: shop['igUrl'],
                                theme: classicTheme,
                              ),

                              _buildSocialButton(
                                icon: FontAwesomeIcons.facebook,
                                url: shop['fbUrl'],
                                theme: classicTheme,
                              ),

                              _buildSocialButton(
                                icon: FontAwesomeIcons.line,
                                url: shop['lineUrl'],
                                theme: classicTheme,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        return StorefrontThemeFrame(
          shopId: widget.shopId,
          theme: ShopFrontendTheme.fromHome(classicTheme),
          child: storefront,
        );
      },
    );
    if (widget.embeddedInDashboard &&
        ShopDashboardEmbeddedScope.maybeOf(context) == null) {
      child = ShopDashboardEmbeddedScope(
        onExitEmbedded: widget.onExitEmbedded,
        child: child,
      );
    }
    return child;
  }

  Widget ShopSectionTitle({
    required IconData icon,
    required String title,
    required HomeThemeModel theme,
    String actionText = '',
    VoidCallback? onTap,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: theme.textColor,
          ),
        ),
        const Spacer(),

        if (actionText.isNotEmpty)
          GestureDetector(
            onTap: onTap,
            child: Text(
              actionText,
              style: TextStyle(
                fontSize: 13,
                color: theme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNoticePreviewCard({
    required HomeThemeModel theme,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.cardBorderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.campaign, size: 22, color: theme.primaryColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Builder(
                builder: (context) {
                  String previewText = '目前尚無公告';
                  bool isPinned = false;
                  String typeLabel = '最新公告';

                  if (_introNotices.isNotEmpty) {
                    final docs = _introNotices.toList();

                    docs.sort((a, b) {
                      final aData = a.data();
                      final bData = b.data();

                      final aPinned = aData['isPinned'] == true;
                      final bPinned = bData['isPinned'] == true;

                      if (aPinned != bPinned) {
                        return aPinned ? -1 : 1;
                      }

                      final aTime = aData['createdAt'];
                      final bTime = bData['createdAt'];

                      if (aTime is! Timestamp || bTime is! Timestamp) return 0;

                      return bTime.compareTo(aTime);
                    });

                    final data = docs.first.data();

                    previewText = data['title']?.toString() ?? '未命名公告';
                    isPinned = data['isPinned'] == true;
                    typeLabel = _announcementTypeLabel(
                      data['type']?.toString() ?? 'normal',
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isPinned)
                        Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '置頂公告',
                            style: TextStyle(
                              fontSize: 10,
                              color: ShopFrontendTheme.contrastOn(
                                theme.primaryColor,
                              ),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                      Text(
                        typeLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: theme.primaryColor,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        previewText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: theme.textColor),
                      ),
                    ],
                  );
                },
              ),
            ),
            Icon(Icons.chevron_right, size: 22, color: theme.primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildFreeModeNoticeCard(
    Map<String, dynamic> shop,
    HomeThemeModel theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.cardBorderColor),
      ),
      child: Column(
        children: [
          Icon(Icons.lock_outline, size: 42, color: theme.primaryColor),

          const SizedBox(height: 12),

          const Text(
            '此店家目前使用免費方案',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),

          const SizedBox(height: 8),

          const Text('線上預約功能將於後續版本提供', textAlign: TextAlign.center),

          const SizedBox(height: 18),

          if ((shop['phone'] ?? '').toString().isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _callPhone(shop['phone']);
                },
                icon: const Icon(Icons.phone),
                label: const Text('直接聯絡店家'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainServiceButton({
    required HomeThemeModel theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.cardBorderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: theme.primaryColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.textColor,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.textColor.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    actionText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 18, color: theme.primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String title,
    String value, {
    required HomeThemeModel theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.primaryColor),
          const SizedBox(width: 8),
          Text(
            '$title：',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: theme.textColor,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: theme.textColor.withValues(alpha: 0.75)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialButton({
    required FaIconData icon,
    required String? url,
    required HomeThemeModel theme,
  }) {
    final isActive = (url ?? '').isNotEmpty;

    return GestureDetector(
      onTap: isActive ? () => _openUrl(url!) : null,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isActive
              ? theme.primaryColor.withValues(alpha: .12)
              : theme.cardColor,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: FaIcon(
            icon,
            size: 28,
            color: isActive ? theme.primaryColor : theme.secondaryTextColor,
          ),
        ),
      ),
    );
  }

  String _announcementTypeLabel(String type) {
    switch (type) {
      case 'important':
        return '重要公告';
      case 'business_hours':
        return '營業異動';
      case 'promotion':
        return '優惠活動';
      case 'checkin_notice':
        return '入住提醒';
      case 'normal':
      default:
        return '一般公告';
    }
  }
}
