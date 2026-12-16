import '../widgets/modern_home/home_section_span.dart';
import '../widgets/store/store_banner_color_field.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_front_home_settings_section.dart';
import 'package:petnest_saas/core/models/home_desktop_layout_setting.dart';
import 'package:petnest_saas/core/models/home_shop_info_setting.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/shop_info_settings_panel.dart';
import 'shop_about_manage_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petnest_saas/core/models/storefront_template_suite.dart';
import 'package:petnest_saas/core/services/storefront_template_service.dart';
import 'package:petnest_saas/core/constants/shop_permission_keys.dart';
import 'package:petnest_saas/core/services/shop_member_permission_service.dart';
import 'package:petnest_saas/core/services/shop_plan_service.dart';
import 'package:petnest_saas/core/services/shop_permission_service.dart';
import 'shop_policy_page.dart';
import 'package:petnest_saas/core/legal_pet/shop_profile_lock.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';
// 檔案名稱：lib/features/shop/pages/shop_theme_setting_page.dart
// 功能說明：設定首頁版型、主題顏色、卡片與圖示樣式
// 🎨 店家前台外觀設定頁

import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'home_preset_settings_page.dart';
import 'package:petnest_saas/core/models/home_section_visibility.dart';
import 'package:petnest_saas/features/shop/pages/shop_environment_manage_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:petnest_saas/core/models/home_about_section_setting.dart';
import 'package:petnest_saas/core/models/home_display_style.dart';
import 'package:petnest_saas/core/models/home_appearance_preset.dart';
import 'package:petnest_saas/core/models/home_information_sections_setting.dart';
import 'package:petnest_saas/core/models/daycare_settings_model.dart';
import 'package:petnest_saas/core/models/home_news_section_setting.dart';
import 'package:petnest_saas/core/models/home_quick_action_setting.dart';
import 'package:petnest_saas/core/models/home_shortcut_gate.dart';
import 'package:petnest_saas/core/models/home_quick_booking_section_setting.dart';
import 'package:petnest_saas/core/models/home_environment_section_setting.dart';
import 'package:petnest_saas/core/models/home_room_section_setting.dart';
import 'package:petnest_saas/core/models/home_shared_entry_section_setting.dart';
import 'package:petnest_saas/core/models/home_text_style_model.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/modern_banner_frame_setting.dart';
import 'package:petnest_saas/core/models/modern_store_home_setting.dart';
import 'package:petnest_saas/core/services/daycare_settings_service.dart';
import 'package:petnest_saas/core/services/home_banner_service.dart';
import 'package:petnest_saas/core/services/store_home_draft_merge.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/features/shop/pages/shop_announcement_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_faq_manage_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_media_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_room_type_page.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/frontend_navigation_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_banner_display_settings.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_color_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_editor_preview.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/store_brand_settings_card.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/store_brand_style.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_quick_action_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_section_order.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/about_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_appearance_preset_strip.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/appearance_category_bar.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_appearance_tabs.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/faq_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/policy_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/review_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/news_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/quick_booking_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/environment_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/room_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/shared_entry_settings_card.dart';

// Feature sections retain the original library and private state.
part 'shop_theme_setting_page_helpers_navigation.dart';
part 'shop_theme_setting_page_helpers_draft.dart';
part 'shop_theme_setting_page_helpers_sections.dart';
part 'shop_theme_setting_page_helpers_persistence.dart';
part 'shop_theme_setting_page_helpers_assets.dart';
part 'shop_theme_setting_page_helpers_presets.dart';
part 'shop_theme_setting_page_helpers_navigation_editor.dart';
part 'shop_theme_setting_page_helpers_workspace.dart';
part 'shop_theme_setting_page_helpers_appearance_editor.dart';
part 'shop_theme_setting_page_helpers_controls.dart';
part 'shop_theme_setting_page_options.dart';

class ShopThemeSettingPage extends StatefulWidget {
  const ShopThemeSettingPage({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopThemeSettingPage> createState() => _ShopThemeSettingPageState();
}

class _ShopThemeSettingPageState extends State<ShopThemeSettingPage>
    with
        SingleTickerProviderStateMixin,
        ShopDashboardLeaveAware<ShopThemeSettingPage> {
  void _updateSplitState(VoidCallback update) => setState(update);

  @override
  bool get dashboardHasUnsavedChanges => _hasUnsaved;
  @override
  bool get dashboardIsBusy =>
      _isSaving || _isUploadingModernLogo || _isUploadingSectionPhoto;
  @override
  Future<bool> dashboardConfirmLeave() async {
    if (dashboardIsBusy) return false;
    if (!_hasUnsaved) return true;
    return _confirmDashboardDiscard();
  }

  final ImagePicker _imagePicker = ImagePicker();

  String _modernLogoUrl = '';
  Uint8List? _modernLogoPreviewBytes;
  bool _isUploadingModernLogo = false;
  final TextEditingController _modernHeaderSubtitleController =
      TextEditingController();
  final TextEditingController _modernBannerTitleController =
      TextEditingController();
  final TextEditingController _modernBannerSubtitleController =
      TextEditingController();

  final TextEditingController _modernBannerButtonTextController =
      TextEditingController();
  final TextEditingController _featuredStoreTitleController =
      TextEditingController(text: ModernStoreHomeSetting.defaultFeaturedTitle);
  final TextEditingController _storeBannerTitleController =
      TextEditingController(text: ModernStoreHomeSetting.defaultBannerTitle);
  final TextEditingController _storeBannerSubtitleController =
      TextEditingController(text: ModernStoreHomeSetting.defaultBannerSubtitle);
  final TextEditingController _storeBannerButtonTextController =
      TextEditingController(
        text: ModernStoreHomeSetting.defaultBannerButtonText,
      );
  bool _showFeaturedStoreProducts = true;
  bool _showStoreBanner = true;
  String _storeCardBackgroundFit = ModernStoreCardFits.cover;
  String _storeCardBackgroundAlignment = ModernStoreCardAlignments.center;
  String _storeCardOverlayPreset = ModernStoreCardOverlays.none;
  String _storeCardOverlayTone = ModernStoreCardOverlayTones.dark;
  String _storeCardTitleColorPreset = ModernStoreCardTextColors.dark;
  String _storeCardSubtitleColorPreset = ModernStoreCardTextColors.dark;
  String _storeCardButtonColorPreset = ModernStoreCardButtonColors.brand;
  String _storeCardContentPosition = ModernStoreCardPositions.centerLeft;
  String _featuredProductLayout = ModernFeaturedProductLayouts.horizontal;
  String _storeEntryLayout = ModernStoreEntryLayouts.banner;
  String _storeEntryPlacement = 'standalone', _storeSectionTitle = '';
  bool _storeHeadingAccent = true;
  String _committedStoreCardImageUrl = '';
  String _committedStoreCardImagePath = '';
  String _storeEntrySecondImageUrl = '';
  String _storeEntrySecondImagePath = '';
  String _selectedLayout = 'classic';
  String _selectedTheme = 'warmOrange';
  String _selectedBackground = 'warmWhite';
  String _selectedCardStyle = 'standard';
  String _selectedIconStyle = 'circle';
  String _selectedDensity = 'comfortable';
  StoreBrandStyle _brandStyle = const StoreBrandStyle();
  List<String> _homeSectionOrder = HomeSectionOrder.normalize(null);
  HomeRoomSectionSetting _roomSection = const HomeRoomSectionSetting();
  HomeSectionVisibility _sectionVisibility = HomeSectionVisibility({});
  HomeSharedEntrySectionSetting _sharedEntrySection =
      const HomeSharedEntrySectionSetting();
  HomeDisplayStyleSetting _displayStyle = HomeDisplayStyleSetting.unset;
  HomeEnvironmentSectionSetting _environmentSection =
      const HomeEnvironmentSectionSetting();
  HomeAboutSectionSetting _aboutSection = const HomeAboutSectionSetting();
  HomeNewsSectionSetting _newsSection = const HomeNewsSectionSetting();
  HomeQuickBookingSectionSetting _quickBookingSection =
      const HomeQuickBookingSectionSetting();
  HomeInformationSectionsSetting _informationSections =
      const HomeInformationSectionsSetting();
  HomeQuickActionSetting _quickActions = const HomeQuickActionSetting();
  int _environmentFocusToken = 0;
  int _aboutFocusToken = 0;
  int _newsFocusToken = 0;
  String? _storePreviewSectionId;
  int _storePreviewFocusToken = 0;
  int _quickBookingFocusToken = 0;
  StreamSubscription<DaycareSettingsModel>? _daycareSettingsSub;
  DaycareSettingsModel? _daycareSettings;
  int _policyFocusToken = 0;
  int _faqFocusToken = 0;
  int _reviewFocusToken = 0;
  int _shopInfoFocusToken = 0;
  HomeDesktopLayoutSetting _desktopLayout = const HomeDesktopLayoutSetting();
  HomeShopInfoSetting _shopInfo = const HomeShopInfoSetting();
  final GlobalKey _appearanceTabBarKey = GlobalKey();
  String? _selectedRoomTypeId;
  int _roomFocusToken = 0;
  HomeTextStyleModel _modernBannerTitleStyle = const HomeTextStyleModel(
    fontSize: 22,
    colorValue: 0xFFFFFFFF,
    isBold: true,
    hasShadow: true,
    alignment: 'left',
  );

  HomeTextStyleModel _modernBannerSubtitleStyle = const HomeTextStyleModel(
    fontSize: 13,
    colorValue: 0xFFFFFFFF,
    isBold: true,
    hasShadow: true,
    alignment: 'left',
  );
  HomeThemeModel _modernTheme = const HomeThemeModel(
    backgroundColorValue: 0xFFFFFBF7,
    cardColorValue: 0xFFFFFFFF,
    cardBorderColorValue: 0xFFFFD9B3,
    primaryColorValue: 0xFFFF8A00,
    textColorValue: 0xFF3A2A20,
  );

  int _modernBannerButtonColorValue = 0xFFFF7A1A;
  int _modernBannerButtonTextColorValue = 0xFFFFFFFF;
  ModernBannerFrameSetting _modernBannerFrame =
      const ModernBannerFrameSetting();
  int _enabledHomeBannerCount = 0;
  late final TabController _tabController;
  final Map<String, Map<String, String>> _layoutSettings = {
    'classic': {
      'theme': 'warmOrange',
      'background': 'warmWhite',
      'cardStyle': 'standard',
      'iconStyle': 'circle',
      'density': 'comfortable',
    },
    'modern': {
      'theme': 'warmOrange',
      'background': 'warmWhite',
      'cardStyle': 'standard',
      'iconStyle': 'circle',
      'density': 'comfortable',
    },
  };

  bool _isSaving = false;
  bool _isUploadingSectionPhoto = false;
  bool _isLoading = true;
  bool _appearanceDirtyValue = false;
  bool get _appearanceDirty => _appearanceDirtyValue;
  set _appearanceDirty(bool value) {
    _appearanceDirtyValue = value;
    // 任何手動草稿修改都結束範本試看，避免左側仍被範本覆蓋。
    if (value) _browsingPresetId = null;
  }

  String? _appearancePresetId;
  String? _pendingSuiteId;
  Stream<bool>? _pageStyleMatch;
  final Map<String, HomeAppearanceDraft> _styleDrafts = {};
  String? _browsingPresetId;
  bool _showStayServiceStrip = true;
  Map<String, dynamic> _loadedShop = <String, dynamic>{};
  FrontendNavigationConfig _navigationConfig =
      FrontendNavigationConfig.defaults();
  FrontendNavigationConfig _savedNavigation =
      FrontendNavigationConfig.defaults();
  final ScrollController _appearanceScroll = ScrollController();
  final List<ScrollController> _appearanceCategoryScrolls =
      List<ScrollController>.generate(
        AppearanceCategories.length,
        (_) => ScrollController(),
      );
  int _appearanceCategory = AppearanceCategories.presets;
  final ScrollController _navigationScroll = ScrollController();
  HomeThemeModel _colorEntryTheme = HomeThemeModel.modernDefault;
  String? _selectedHomeSection;
  int _homeCanvasPane = 0;
  int _appearanceCanvasPane = 1;
  final GlobalKey _headerSettingsKey = GlobalKey();
  final GlobalKey _bannerSettingsKey = GlobalKey();
  final GlobalKey _sharedEntrySettingsKey = GlobalKey();
  final GlobalKey _storeSettingsKey = GlobalKey();
  final GlobalKey<StoreFrontHomeSettingsSectionState> _storeEntryEditorKey =
      GlobalKey<StoreFrontHomeSettingsSectionState>();
  ModernStoreHomeSetting _loadedStoreHomeSetting =
      const ModernStoreHomeSetting();
  final GlobalKey _pendingSettingsKey = GlobalKey();
  // ========================
  // 快速聯絡按鈕
  // ========================

  bool _floatingButtonEnabled = false;
  String _floatingButtonSize = 'medium';
  String _floatingButtonType = ShopChatService.floatingTypePetnestChat;
  bool _chatProvisioned = false;
  String _shopPhone = '';
  String _shopLineUrl = '';
  String _shopFacebookUrl = '';
  String _shopInstagramUrl = '';

  final TextEditingController _floatingButtonLabelController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: ModernHomeAppearanceTabs.length,
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);
    _bindModernDraftListeners();
    _daycareSettingsSub = DaycareSettingsService.instance
        .stream(widget.shopId)
        .listen((DaycareSettingsModel settings) {
          if (!mounted) {
            return;
          }
          setState(() => _daycareSettings = settings);
        }, onError: (Object _) {});
    _loadSettings();
  }

  @override
  void dispose() {
    _daycareSettingsSub?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    for (final TextEditingController controller in <TextEditingController>[
      _modernHeaderSubtitleController,
      _modernBannerTitleController,
      _modernBannerSubtitleController,
      _modernBannerButtonTextController,
      _featuredStoreTitleController,
      _storeBannerTitleController,
      _storeBannerSubtitleController,
      _storeBannerButtonTextController,
    ]) {
      controller.removeListener(_onModernDraftChanged);
    }
    _modernHeaderSubtitleController.dispose();
    _modernBannerTitleController.dispose();
    _modernBannerSubtitleController.dispose();
    _modernBannerButtonTextController.dispose();
    _featuredStoreTitleController.dispose();
    _storeBannerTitleController.dispose();
    _storeBannerSubtitleController.dispose();
    _storeBannerButtonTextController.dispose();
    _floatingButtonLabelController.dispose();
    _appearanceScroll.dispose();
    for (final ScrollController controller in _appearanceCategoryScrolls) {
      controller.dispose();
    }
    _navigationScroll.dispose();
    super.dispose();
  }

  HomeNewsAvailability? _newsAvailability;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('前台外觀設定')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final bool desktopModern =
        MediaQuery.sizeOf(context).width >= 1100 && _selectedLayout == 'modern';
    final bool pinSaveOnEditor = desktopModern;
    return PopScope(
      canPop: !_hasUnsaved && !dashboardIsBusy,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop || !_hasUnsaved) {
          return;
        }
        _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFCF7),
        appBar: AppBar(
          title: const Text('前台外觀設定'),
          backgroundColor: const Color(0xFFFFFCF7),
          surfaceTintColor: Colors.transparent,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(72),
            child: Listener(
              onPointerSignal: _onAppearanceTabSignal,
              child: TabBar(
                key: _appearanceTabBarKey,
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(icon: Icon(Icons.palette_outlined), text: '外觀設定'),
                  Tab(icon: Icon(Icons.bedroom_parent_outlined), text: '房型展示'),
                  Tab(icon: Icon(Icons.yard_outlined), text: '環境展示'),
                  Tab(icon: Icon(Icons.favorite_border), text: '關於我們'),
                  Tab(icon: Icon(Icons.campaign_outlined), text: '消息展示'),
                  Tab(icon: Icon(Icons.event_available_outlined), text: '快速預約'),
                  Tab(icon: Icon(Icons.description_outlined), text: '入住須知'),
                  Tab(icon: Icon(Icons.quiz_outlined), text: '常見問題'),
                  Tab(icon: Icon(Icons.star_outline), text: '顧客評價'),
                  Tab(icon: Icon(Icons.menu_rounded), text: '導覽設定'),
                  Tab(icon: Icon(Icons.storefront_outlined), text: '店家資訊'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildAppearancePane(desktopModern),
            _buildRoomPane(desktopModern),
            _buildEnvironmentPane(desktopModern),
            _buildAboutPane(desktopModern),
            _buildNewsPane(desktopModern),
            _buildQuickBookingPane(desktopModern),
            _buildPolicyPane(desktopModern),
            _buildFaqPane(desktopModern),
            _buildReviewPane(desktopModern),
            _buildNavigationPane(desktopModern),
            _buildShopInfoPane(desktopModern),
          ],
        ),
        bottomNavigationBar: pinSaveOnEditor ? null : _saveBar(),
      ),
    );
  }
}
