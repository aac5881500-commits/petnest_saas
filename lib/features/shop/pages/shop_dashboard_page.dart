import 'package:petnest_saas/core/widgets/admin_mobile_density.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_global_host.dart';
import 'package:petnest_saas/features/shop/pages/platform_billing_page.dart';
import 'package:petnest_saas/core/services/inspection_owner_context.dart';
import '../widgets/shop_frontend_preview_policy.dart';
import 'package:petnest_saas/features/shop/pages/campaigns/shop_campaign_center_page.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:petnest_saas/features/auth/pages/home_page.dart';
import 'package:petnest_saas/features/shop/widgets/shop_platform_home_button.dart';
import 'package:petnest_saas/core/navigation/shop_dashboard_module_access.dart';
import 'package:petnest_saas/core/models/pet_service_module.dart';
import 'package:petnest_saas/features/shop/pages/services/shop_service_module_hub.dart';
import 'package:petnest_saas/core/services/shop_intro_content_status.dart';
import 'package:petnest_saas/features/shop/widgets/shop_feature_tour.dart';
import 'dart:async';
import 'package:petnest_saas/core/services/stay_booking_readiness.dart';
import 'package:petnest_saas/core/services/shop_policy_service.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';
import 'package:petnest_saas/core/legal_pet/shop_profile_lock.dart';
import 'package:petnest_saas/features/shop/widgets/shop_opening_progress.dart';
// 檔案名稱：lib/features/shop/pages/shop_dashboard_page.dart
// 功能說明：店家後台首頁，支援手機單欄與桌機多欄的響應式模組導覽。

import 'daily_care_setting_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petnest_saas/core/constants/shop_modules.dart';
import 'package:petnest_saas/core/constants/shop_roles.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/core/services/shop_member_permission_service.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/core/models/daycare_settings_model.dart';
import 'package:petnest_saas/core/services/daycare_settings_service.dart';
import 'package:petnest_saas/core/widgets/shop_task_center_button.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_entry.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_layout.dart';
import 'package:petnest_saas/features/shop/pages/shop_frontend_preview_page.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_workspace.dart';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_preview_frame.dart';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_phone_preview.dart';
import 'package:petnest_saas/features/shop/pages/shop_basic_info_page.dart';
import 'package:petnest_saas/features/shop/shop_admin_welcome.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_welcome_dialog.dart';
import 'package:petnest_saas/features/shop/pages/shop_booking_setup_center_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_business_info_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_media_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_module_settings_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_permission_settings_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_daycare_settings_page.dart';
import 'package:petnest_saas/features/admin/pages/admin_member_list_page.dart';
import 'package:petnest_saas/features/admin/pages/admin_payment_center_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_policy_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_pre_arrival_guide_setting_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_custom_form_settings_page.dart';
import 'package:petnest_saas/features/room/pages/room_dashboard_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_camera_access_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_addon_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_payment_setting_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_environment_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_about_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_announcement_manage_page.dart';
import 'package:petnest_saas/core/constants/shop_permission_keys.dart';
import 'package:petnest_saas/features/shop/pages/store/shop_store_hub_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_contact_platform_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_theme_setting_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_faq_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_platform_notification_page.dart';
import 'package:petnest_saas/core/services/shop_plan_service.dart';
import 'package:petnest_saas/features/shop/pages/shop_payout_setting_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_report_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_owner_report_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_device_page.dart';
import 'package:petnest_saas/features/shop/widgets/camera/shop_camera_share_entry.dart';
import 'package:petnest_saas/features/admin/pages/admin_review_list_page.dart';
import 'package:petnest_saas/features/admin/pages/admin_point_redemption_list_page.dart';
import 'package:petnest_saas/features/shop/widgets/inventory/inventory_management_hub.dart';

// Feature sections retain the original library and private state.
part 'shop_dashboard_page_helpers_onboarding.dart';
part 'shop_dashboard_page_helpers_navigation.dart';
part 'shop_dashboard_page_helpers_permissions.dart';
part 'shop_dashboard_page_helpers_preview.dart';
part 'shop_dashboard_page_helpers_workspace.dart';
part 'shop_dashboard_page_navigation_widgets.dart';
part 'shop_dashboard_page_basic_info.dart';
part 'shop_dashboard_page_hotel_tabs.dart';
part 'shop_dashboard_page_plan_and_menu.dart';
part 'shop_dashboard_page_responsive_layout.dart';

/// The inspection shell reuses the owner's actual menu widgets without mounting
/// writable owner pages or their Firestore subscriptions. Data and navigation
/// are supplied by the authenticated inspection host.
class ShopDashboardInspectionView extends StatelessWidget {
  const ShopDashboardInspectionView({
    super.key,
    required this.shopId,
    required this.shop,
    required this.onOpenEntry,
    this.onLock,
    this.onExit,
  });
  final VoidCallback? onLock, onExit;
  final String shopId;
  final Map<String, dynamic> shop;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) => _InspectionMenuScope(
    onOpenEntry: onOpenEntry,
    child: DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${shop['name'] ?? '店家'}｜唯讀後台'),
          leading: onExit == null ? null : BackButton(onPressed: onExit),
          actions: [
            if (onLock != null)
              IconButton(
                onPressed: onLock,
                tooltip: '鎖定查核',
                icon: const Icon(Icons.lock_outline),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: '基本資訊'),
              Tab(text: '貓咪旅店'),
              Tab(text: '表格統計'),
            ],
          ),
        ),
        body: Column(
          children: [
            const Material(
              color: Color(0xFFFFF4DA),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.visibility_outlined, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '最高權限唯讀查核・無法儲存、退款或傳訊\n查核資料可另外透過工作台彙整與下載。',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _BasicInfoTab(
                    shopId: shopId,
                    shop: shop,
                    currentUserRole: ShopRoles.owner,
                    memberData: const {'role': ShopRoles.owner},
                    isProfileComplete: true,
                    showSetupReminder: false,
                    onPreviewFrontend: () => onOpenEntry('前台預覽'),
                  ),
                  _CatHotelTab(
                    shopId: shopId,
                    shop: shop,
                    isProfileComplete: true,
                    memberData: const {'role': ShopRoles.owner},
                    daycareOn: shop['daycareEnabled'] == true,
                  ),
                  _ReportsTab(shopId: shopId, currentUserRole: ShopRoles.owner),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Navigation is intercepted before a production editor builder can execute.
class _InspectionMenuScope extends InheritedWidget {
  const _InspectionMenuScope({required this.onOpenEntry, required super.child});
  final ValueChanged<String> onOpenEntry;
  static _InspectionMenuScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InspectionMenuScope>();
  @override
  bool updateShouldNotify(_InspectionMenuScope oldWidget) =>
      oldWidget.onOpenEntry != onOpenEntry;
}

class ShopDashboardPage extends StatefulWidget {
  const ShopDashboardPage({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopDashboardPage> createState() => _ShopDashboardPageState();
}

class _ShopDashboardPageState extends State<ShopDashboardPage> {
  void _updateSplitState(VoidCallback update) => setState(update);

  late final ShopAdminWorkspaceController _workspace =
      ShopAdminWorkspaceController();

  late ShopFeatureTourController _featureTour;
  StreamSubscription<User?>? _tourAuthSubscription;
  bool _tourHandoffInProgress = false;

  final _basicNavigation = ShopDashboardNavigation(
    moduleId: ShopModules.basicInfo,
  );
  final _catNavigation = ShopDashboardNavigation(
    moduleId: ShopModules.catHotel,
  );
  // 安親條件只訂閱一次，供卡片與快速選單共用。
  late Stream<DaycareSettingsModel> _daycareStream;
  final _navigationScopeKey = GlobalKey();
  late Stream<Map<String, dynamic>?> _shopStream;
  bool _basicDetailWasOpen = false;
  String? _currentUserRole;
  Map<String, dynamic>? _currentMemberData;
  bool _roleLoaded = false;
  bool _frontendPrefsLoaded = false;
  bool _frontendOpenPref = false;
  bool _frontendExpanded = false;
  bool _welcomeScheduled = false;
  bool _welcomeVisible = false;
  bool _dashboardWasCurrent = true;
  int _dashboardVisit = 0;
  final GlobalKey _frontendTabBarViewKey = GlobalKey();
  final GlobalKey<ShopFrontendPreviewFrameState> _frontendPreviewKey =
      GlobalKey<ShopFrontendPreviewFrameState>();

  @override
  void initState() {
    super.initState();
    _initFeatureTour();
    ShopFeatureTourRequest.pending.addListener(_consumeFeatureTour);
    _tourAuthSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      if (mounted && (user?.uid ?? '') != _featureTour.uid) {
        _featureTour.pause();
        if (ShopFeatureTourRequest.pending.value?.$1 == _featureTour.uid) {
          ShopFeatureTourRequest.pending.value = null;
        }
        _featureTour.dispose();
        _initFeatureTour();
        setState(() {
          _roleLoaded = false;
          _currentMemberData = null;
          _currentUserRole = null;
          _workspace.revokeChat();
        });
        _loadRole();
      }
    });
    _shopStream = ShopService.instance.streamShop(widget.shopId);
    _daycareStream = DaycareSettingsService.instance.stream(widget.shopId);
    _loadRole();
    _updateLastActiveAt();
    _loadFrontendPrefs();
    _basicNavigation.addListener(_onBasicNavigationChanged);
    _catNavigation.addListener(_onCatNavigationChanged);
  }

  bool _catDetailWasOpen = false;

  @override
  void didUpdateWidget(covariant ShopDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId == widget.shopId) return;
    if (ShopFeatureTourRequest.pending.value?.$2 == oldWidget.shopId) {
      ShopFeatureTourRequest.pending.value = null;
    }
    _featureTour.dispose();
    _initFeatureTour();
    _shopStream = ShopService.instance.streamShop(widget.shopId);
    _daycareStream = DaycareSettingsService.instance.stream(widget.shopId);
    _welcomeScheduled = false;
    _dashboardVisit++;
    _roleLoaded = false;
    _currentMemberData = null;
    _currentUserRole = null;
    _workspace.revokeChat();
    _loadRole();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _consumeFeatureTour();
    if (FirebaseAuth.instance.currentUser?.uid != _featureTour.uid) {
      _featureTour.pause();
    }
    _workspace.chat.useSingleWorkspace = false;
    ShopChatGlobalSession.register(
      workspace: _workspace,
      shopId: widget.shopId,
      route: ModalRoute.of(context),
    );
    final current = ModalRoute.of(context)?.isCurrent ?? false;
    // The reminder's own dialog is part of this visit, not a navigation away.
    if (_welcomeVisible || current == _dashboardWasCurrent) return;
    _dashboardWasCurrent = current;
    _dashboardVisit++;
    if (current) _welcomeScheduled = false;
  }

  @override
  void dispose() {
    ShopFeatureTourRequest.pending.removeListener(_consumeFeatureTour);
    _tourAuthSubscription?.cancel();
    _featureTour.dispose();
    _basicNavigation.dispose();
    _catNavigation.dispose();
    ShopChatGlobalSession.unregister(_workspace);
    _workspace.dispose();
    super.dispose();
  }

  bool _returningToPlatform = false;

  @override
  Widget build(BuildContext context) =>
      AdminMobileDensity(child: Builder(builder: _buildSplitContent));
}

/// Keeps one controller across navigation layout changes, retaining selection by
/// module identity when permissions or enabled modules change.
class _DashboardModuleHost extends StatefulWidget {
  const _DashboardModuleHost({required this.modules, required this.builder});

  final List<String> modules;
  final Widget Function(BuildContext, TabController) builder;

  @override
  State<_DashboardModuleHost> createState() => _DashboardModuleHostState();
}

// 功能說明：主模組與基本資訊快速入口共用同一條固定導航。

// 功能說明：僅調整貓咪旅店寬版入口密度，不改共用 Grid 預設。
