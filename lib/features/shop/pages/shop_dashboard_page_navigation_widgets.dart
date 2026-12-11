part of 'shop_dashboard_page.dart';

class _DashboardModuleHostState extends State<_DashboardModuleHost>
    with TickerProviderStateMixin {
  late TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: widget.modules.length, vsync: this);
  }

  @override
  void didUpdateWidget(covariant _DashboardModuleHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.modules.length != widget.modules.length ||
        Iterable<int>.generate(
          widget.modules.length,
        ).any((index) => oldWidget.modules[index] != widget.modules[index]);
    if (!changed) return;
    final selected = oldWidget.modules.isEmpty
        ? null
        : oldWidget.modules[_controller.index];
    final nextIndex = selected == null ? -1 : widget.modules.indexOf(selected);
    _controller.dispose();
    _controller = TabController(
      length: widget.modules.length,
      initialIndex: nextIndex < 0 ? 0 : nextIndex,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => widget.builder(context, _controller),
  );
}

class _DashboardSideNavigation extends StatefulWidget {
  const _DashboardSideNavigation({
    required this.modules,
    required this.onPlatformHome,
    required this.controller,
    required this.labelFor,
    required this.iconFor,
    required this.sections,
    required this.navigation,
    required this.onModuleSelected,
    required this.onOpen,
    this.detailModule,
  });
  final List<String> modules;
  final Future<void> Function() onPlatformHome;
  final TabController controller;
  final String Function(String) labelFor;
  final IconData Function(String) iconFor;
  final List<_DashboardSection> sections;
  final ShopDashboardNavigation navigation;
  final Future<void> Function(int) onModuleSelected;
  final Future<void> Function(String) onOpen;
  final String? detailModule;
  @override
  State<_DashboardSideNavigation> createState() =>
      _DashboardSideNavigationState();
}

class _DashboardSideNavigationState extends State<_DashboardSideNavigation> {
  final _scroll = ScrollController();
  final Map<String, GlobalKey> _anchors = {};
  String? _lastSelected;
  String? _lastModule;
  @override
  void initState() {
    super.initState();
    widget.navigation.addListener(_selectionChanged);
    widget.controller.addListener(_moduleChanged);
    _lastModule = widget.modules.isEmpty
        ? null
        : widget.modules[widget.controller.index];
  }

  void _moduleChanged() {
    if (!mounted || widget.modules.isEmpty) return;
    final module = widget.modules[widget.controller.index];
    if (module == _lastModule) return;
    _lastModule = module;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _anchors['module:$module']?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant _DashboardSideNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigation != widget.navigation) {
      oldWidget.navigation.removeListener(_selectionChanged);
      widget.navigation.addListener(_selectionChanged);
      _lastSelected = null;
      _selectionChanged();
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_moduleChanged);
      widget.controller.addListener(_moduleChanged);
    }
    _moduleChanged();
  }

  void _selectionChanged() {
    if (!mounted || widget.navigation.selected == _lastSelected) return;
    _lastSelected = widget.navigation.selected;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _anchors[_lastSelected]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 160),
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  void dispose() {
    widget.navigation.removeListener(_selectionChanged);
    widget.controller.removeListener(_moduleChanged);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget item(
      String title,
      IconData icon,
      bool selected,
      VoidCallback? onTap, {
      String? id,
      bool child = false,
    }) => Padding(
      key: id == null ? null : _anchors.putIfAbsent(id, () => GlobalKey()),
      padding: EdgeInsets.only(bottom: 4, left: child ? 8 : 0),
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: .09)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: colors.primary.withValues(alpha: .05),
          child: Semantics(
            selected: selected,
            button: true,
            enabled: onTap != null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: child ? 10 : 12,
              ),
              child: Row(
                children: [
                  Icon(
                    onTap == null ? Icons.lock_outline : icon,
                    size: child ? 17 : 21,
                    color: selected ? colors.primary : _DashboardLayout.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: child ? 13 : 14,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _DashboardLayout.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _DashboardLayout.cardBorder)),
      ),
      child: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.controller,
                widget.navigation,
              ]),
              builder: (context, _) => ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(10, 20, 10, 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
                    child: Text(
                      widget.navigation.hasDetail
                          ? (widget.detailModule == ShopModules.catHotel
                                ? '貓咪旅店快速選單'
                                : '基本資訊快速選單')
                          : '店家後台',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!widget.navigation.hasDetail)
                    for (var index = 0; index < widget.modules.length; index++)
                      item(
                        widget.labelFor(widget.modules[index]),
                        widget.iconFor(widget.modules[index]),
                        widget.controller.index == index,
                        () => widget.onModuleSelected(index),
                        id: 'module:${widget.modules[index]}',
                      ),
                  if (widget.navigation.hasDetail) ...[
                    item(
                      widget.detailModule == ShopModules.catHotel
                          ? '返回貓咪旅店總覽'
                          : '返回後台總覽',
                      Icons.arrow_back,
                      false,
                      () {
                        final index = widget.modules.indexOf(
                          widget.detailModule ?? ShopModules.basicInfo,
                        );
                        if (index >= 0) widget.onModuleSelected(index);
                      },
                    ),
                    for (final section in widget.sections.where(
                      (section) => section.children.isNotEmpty,
                    )) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 8, 6),
                        child: Text(
                          section.title ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _DashboardLayout.muted,
                          ),
                        ),
                      ),
                      for (final entry
                          in section.children.whereType<_MenuTile>())
                        if (!_orderSubpages.containsKey(entry.destinationId) ||
                            widget.navigation.selected == _orderManagementId ||
                            _orderSubpages.containsKey(
                              widget.navigation.selected,
                            ))
                          Padding(
                            padding: EdgeInsets.only(
                              left:
                                  _orderSubpages.containsKey(
                                    entry.destinationId,
                                  )
                                  ? 18
                                  : 0,
                            ),
                            child: item(
                              entry.title,
                              entry.icon,
                              entry.destinationId != null &&
                                  widget.navigation.selected ==
                                      entry.destinationId,
                              !entry.enabled
                                  ? null
                                  : () {
                                      if (entry.destinationId != null) {
                                        widget.onOpen(entry.destinationId!);
                                      } else {
                                        entry.open(context);
                                      }
                                    },
                              id: entry.destinationId,
                              child: true,
                            ),
                          ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: ShopPlatformHomeButton(
                onPressed: () {
                  widget.onPlatformHome();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _openBasicInfoPage(BuildContext context, String id, WidgetBuilder page) {
  final scope = ShopDashboardNavigationScope.maybeOf(context);
  if (scope != null && scope.desktop) {
    scope.openEntry(id);
  } else {
    final destination =
        const {
          'ShopEnvironmentManagePage',
          'ShopAboutManagePage',
          'ShopAnnouncementManagePage',
          'ShopFaqManagePage',
        }.contains(id)
        ? page(context)
        : null;
    final introShopId = switch (destination) {
      ShopEnvironmentManagePage p => p.shopId,
      ShopAboutManagePage p => p.shopId,
      ShopAnnouncementManagePage p => p.shopId,
      ShopFaqManagePage p => p.shopId,
      _ => null,
    };
    Navigator.of(context, rootNavigator: true)
        .push(
          MaterialPageRoute<void>(
            settings:
                (id == _orderManagementId || _orderSubpages.containsKey(id))
                ? RouteSettings(name: id)
                : null,
            builder: destination == null ? page : (_) => destination,
          ),
        )
        .whenComplete(() {
          if (introShopId != null) ShopIntroContent.notifyReturned(introShopId);
        });
  }
}

/// ===== 基本資訊分頁 =====
class _BasicInfoTab extends StatelessWidget {
  const _BasicInfoTab({
    required this.shopId,
    required this.shop,
    required this.currentUserRole,
    required this.memberData,
    required this.isProfileComplete,
    required this.showSetupReminder,
    required this.onPreviewFrontend,
  });
  final Map<String, dynamic> shop;
  final String shopId;
  final String? currentUserRole;
  final Map<String, dynamic>? memberData;
  final bool isProfileComplete;
  final bool showSetupReminder;
  final VoidCallback onPreviewFrontend;
  bool _can(String permissionKey) {
    if (currentUserRole == ShopRoles.owner) return true;
    return ShopService.instance.hasPermission(memberData, permissionKey);
  }

  List<Widget> menuChildren(BuildContext context) {
    final canUsePublicPage = ShopPlanService.canUsePublicPage(shop);
    final canUseAnnouncement = ShopPlanService.canUseAnnouncement(shop);
    final canUseFaq = ShopPlanService.canUseFaq(shop);

    final canUseBusinessInfo = ShopPlanService.canUseBusinessInfo(shop);
    final canUseShopBanner = ShopPlanService.canUseShopBanner(shop);
    final canUseEnvironment = ShopPlanService.canUseEnvironment(shop);
    final canUseAboutUs = ShopPlanService.canUseAboutUs(shop);

    final openingGuideEligible =
        _InspectionMenuScope.of(context) == null &&
        !InspectionOwnerContext.active &&
        currentUserRole == ShopRoles.owner &&
        FirebaseAuth.instance.currentUser != null &&
        ShopService.instance
            .normalizeEnabledModules(shop['enabledModules'])
            .any(
              (module) =>
                  module == ShopModules.catHotel ||
                  module == ShopModules.dogHotel,
            ) &&
        ShopAdminWelcome.isNewShop(shop);

    final children = <Widget>[
      if (_InspectionMenuScope.of(context) == null)
        _ShopPlanStatusCard(shopId: shopId),
      if (currentUserRole == ShopRoles.owner)
        _MenuTile(
          title: '平台方案與續費',
          subtitle: '查看平台使用費、付款紀錄與管理自動續訂',
          icon: Icons.credit_card_outlined,
          destinationId: 'PlatformBillingPage',
          pageBuilder: (_) => PlatformBillingPage(shopId: shopId),
        ),
      if (openingGuideEligible)
        ShopOpeningProgress(
          shopId: shopId,
          shop: shop,
          userId: FirebaseAuth.instance.currentUser!.uid,
        ),
      if (showSetupReminder &&
          currentUserRole == ShopRoles.owner &&
          !openingGuideEligible)
        ShopAdminWelcomeReminder(
          onOpen: currentUserRole == ShopRoles.owner
              ? () => _openBasicInfoPage(
                  context,
                  'ShopBasicInfoPage',
                  (_) => ShopBasicInfoPage(shopId: shopId),
                )
              : null,
        ),
      _DashboardSection(
        title: '店家資料',
        children: [
          if (currentUserRole == ShopRoles.owner)
            _MenuTile(
              title: '店家基本資料',
              subtitle: '設定店名、類型、地址、電話與介紹',
              icon: Icons.store,
              destinationId: 'ShopBasicInfoPage',
              pageBuilder: (_) => ShopBasicInfoPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.editBusinessInfo))
            _MenuTile(
              title: '營業資訊',
              subtitle: canUseBusinessInfo ? '設定營業時間與服務項目' : '升級方案解鎖',
              icon: Icons.schedule,
              enabled: canUseBusinessInfo,
              destinationId: 'ShopBusinessInfoPage',
              pageBuilder: (_) => ShopBusinessInfoPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.editMedia))
            _MenuTile(
              title: '店家封面',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : (canUseShopBanner ? '上傳封面圖片' : '升級方案解鎖'),
              icon: Icons.image,
              enabled: isProfileComplete && canUseShopBanner,
              destinationId: 'ShopMediaPage',
              pageBuilder: (_) => ShopMediaPage(shopId: shopId),
            ),
          if (currentUserRole == ShopRoles.owner)
            _MenuTile(
              title: '收款帳戶 / 金流設定',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : '管理銀行轉帳收款資料，未來金流設定也會放這裡',
              icon: Icons.account_balance,
              enabled: isProfileComplete,
              destinationId: 'ShopPayoutSettingPage',
              pageBuilder: (_) => ShopPayoutSettingPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.managePaymentSettings))
            _MenuTile(
              title: '金流中心',
              subtitle: isProfileComplete ? '查看交易紀錄、付款狀態與金流資料' : '請先完成基本資料',
              icon: Icons.payments_outlined,
              enabled: isProfileComplete,
              destinationId: 'AdminPaymentCenterPage',
              pageBuilder: (_) => AdminPaymentCenterPage(shopId: shopId),
            ),
        ],
      ),
      _DashboardSection(
        title: '前台內容',
        children: [
          if (_can(ShopPermissionKeys.manageFrontendContent))
            _MenuTile(
              title: '前台外觀設定',
              subtitle: !isProfileComplete ? '請先完成基本資料' : '設定首頁版型、主題顏色與整體外觀',
              icon: Icons.design_services_outlined,
              enabled: isProfileComplete,
              destinationId: 'ShopThemeSettingPage',
              pageBuilder: (_) => ShopThemeSettingPage(shopId: shopId),
            ),

          if (_can(ShopPermissionKeys.manageFrontendContent))
            _MenuTile(
              title: '環境介紹管理',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : (canUseEnvironment ? '設定環境照片、介紹文案與展示內容' : '升級方案解鎖'),
              icon: Icons.apartment_rounded,
              enabled: isProfileComplete && canUseEnvironment,
              destinationId: 'ShopEnvironmentManagePage',
              pageBuilder: (_) => ShopEnvironmentManagePage(shopId: shopId),
            ),

          if (_can(ShopPermissionKeys.manageFrontendContent))
            _MenuTile(
              title: '關於我們管理',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : (canUseAboutUs ? '設定品牌故事、理念與介紹內容' : '升級方案解鎖'),
              icon: Icons.favorite_border,
              enabled: isProfileComplete && canUseAboutUs,
              destinationId: 'ShopAboutManagePage',
              pageBuilder: (_) => ShopAboutManagePage(shopId: shopId),
            ),

          if (_can(ShopPermissionKeys.manageFrontendContent))
            _MenuTile(
              title: '公告管理',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : (canUseAnnouncement ? '新增、編輯、上下架店家公告' : '升級方案解鎖'),
              icon: Icons.campaign,
              enabled: isProfileComplete && canUseAnnouncement,
              destinationId: 'ShopAnnouncementManagePage',
              pageBuilder: (_) => ShopAnnouncementManagePage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.manageFrontendContent))
            _MenuTile(
              title: '常見問題管理',
              subtitle: !isProfileComplete
                  ? '請先完成基本資料'
                  : (canUseFaq ? '新增、編輯、上下架常見問題' : '升級方案解鎖'),
              icon: Icons.help_outline,
              enabled: isProfileComplete && canUseFaq,
              destinationId: 'ShopFaqManagePage',
              pageBuilder: (_) => ShopFaqManagePage(shopId: shopId),
            ),

          _MenuTile(
            title: '前台預覽',
            subtitle: !isProfileComplete
                ? '請先完成基本資料'
                : (canUsePublicPage ? '在完整手機前台中操作客戶畫面' : '升級方案解鎖'),
            icon: Icons.visibility,
            enabled: isProfileComplete && canUsePublicPage,
            onTap: onPreviewFrontend,
          ),
        ],
      ),
      _DashboardSection(
        title: '會員系統',
        children: [
          if (_can(ShopPermissionKeys.manageMembers))
            _MenuTile(
              title: '會員管理',
              subtitle: '查看會員資料與訂單紀錄',
              icon: Icons.people,
              enabled: isProfileComplete,
              badgeSource: () => FirebaseFirestore.instance
                  .collection('member_link_requests')
                  .where('shopId', isEqualTo: shopId)
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              badgeSubtitle: (badgeTotal) => badgeTotal > 0
                  ? '查看會員資料與訂單紀錄｜有 $badgeTotal 筆會員綁定申請'
                  : '查看會員資料與訂單紀錄',
              destinationId: 'AdminMemberListPage',
              pageBuilder: (_) => AdminMemberListPage(shopId: shopId),
            ),

          if ([
            ShopPermissionKeys.manageCampaignDrafts,
            ShopPermissionKeys.sendMemberCampaigns,
            ShopPermissionKeys.viewMemberCampaigns,
          ].any(_can))
            _MenuTile(
              title: '會員推廣與通知',
              subtitle: '會員群發、指定客戶、推廣草稿與發送紀錄',
              icon: Icons.campaign_outlined,
              enabled: isProfileComplete,
              destinationId: 'ShopCampaignCenterPage',
              pageBuilder: (_) => ShopCampaignCenterPage(shopId: shopId),
            ),

          if (_can(ShopPermissionKeys.manageReviews))
            _MenuTile(
              title: '評價管理',
              subtitle: '查看客戶評價、照片與店家回覆',
              icon: Icons.star_rate_rounded,
              enabled: isProfileComplete,
              destinationId: 'AdminReviewListPage',
              pageBuilder: (_) => AdminReviewListPage(shopId: shopId),
            ),
        ],
      ),
      _DashboardSection(
        title: '後台管理',
        children: [
          _MenuTile(
            title: '平台通知',
            subtitle: '查看平台發送的方案、停權、審核與系統通知',
            icon: Icons.notifications_active_outlined,
            badgeSource: () => FirebaseFirestore.instance
                .collection('shop_notifications')
                .where('shopId', isEqualTo: shopId)
                .where('status', isEqualTo: 'unread')
                .snapshots(),
            badgeSubtitle: (badgeTotal) => badgeTotal > 0
                ? '有 $badgeTotal 則未讀平台通知'
                : '查看平台發送的方案、停權、審核與系統通知',
            badgeFilter: (doc) {
              final data = doc.data() as Map<String, dynamic>;
              return (data['shopId'] ?? '').toString() == shopId &&
                  (data['status'] ?? '').toString() == 'unread';
            },
            destinationId: 'ShopPlatformNotificationPage',
            pageBuilder: (_) => ShopPlatformNotificationPage(shopId: shopId),
          ),

          _MenuTile(
            title: '聯絡平台',
            subtitle: '向平台回報問題、提出需求或聯絡客服',
            icon: Icons.support_agent,
            destinationId: 'ShopContactPlatformPage',
            pageBuilder: (_) => ShopContactPlatformPage(shopId: shopId),
          ),

          _MenuTile(
            title: '模組設定',
            subtitle: currentUserRole == ShopRoles.owner
                ? '控制哪些模組顯示在後台'
                : '目前只有老闆可修改',
            icon: Icons.dashboard_customize,
            enabled: currentUserRole == ShopRoles.owner,
            destinationId: 'ShopModuleSettingsPage',
            pageBuilder: (_) => ShopModuleSettingsPage(
              shopId: shopId,
              currentUserRole: currentUserRole,
            ),
          ),
          _MenuTile(
            title: '權限設定',
            subtitle: currentUserRole == ShopRoles.owner
                ? '管理店長、員工與功能權限'
                : currentUserRole == ShopRoles.manager
                ? '可管理已授權的一般員工'
                : '目前無法修改權限',
            icon: Icons.admin_panel_settings,
            enabled:
                currentUserRole == ShopRoles.owner ||
                (currentUserRole == ShopRoles.manager && _can(ShopPermissionKeys.manageStaff)) ||
                _can(ShopPermissionKeys.viewActionLogs),
            destinationId: 'ShopPermissionSettingsPage',
            pageBuilder: (_) => ShopPermissionSettingsPage(
              shopId: shopId,
              currentUserRole: currentUserRole,
            ),
          ),
        ],
      ),
    ];
    return children;
  }

  @override
  Widget build(BuildContext context) {
    final children = menuChildren(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 1180 &&
            (_DashboardWorkspaceScope.maybeOf(context)?.enabled ?? false);
        if (!wide) return _DashboardResponsiveBody(children: children);
        final sections = children.whereType<_DashboardSection>().toList();
        Widget column(Iterable<_DashboardSection> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items.where((s) => s.children.isNotEmpty))
              Padding(padding: const EdgeInsets.only(bottom: 18), child: item),
          ],
        );
        return _BasicInfoWideScope(
          enabled: true,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                children: [
                  const Text(
                    '基本資訊',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _DashboardLayout.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '管理店家資料、前台內容與後台設定',
                    style: TextStyle(
                      fontSize: 13,
                      color: _DashboardLayout.muted,
                    ),
                  ),
                  for (final child in children.where(
                    (child) => child is! _DashboardSection,
                  )) ...[
                    if (child is! ShopOpeningProgress)
                      const SizedBox(height: 18),
                    child,
                  ],
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 65, child: column(sections.take(2))),
                      const SizedBox(width: 18),
                      Expanded(flex: 35, child: column(sections.skip(2))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
