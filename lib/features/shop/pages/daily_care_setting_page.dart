import 'package:petnest_saas/features/shop/widgets/hotel_admin_scaffold.dart';
import 'package:petnest_saas/features/shop/widgets/shop_feature_tour.dart';
// 檔案名稱：lib/features/shop/pages/daily_care_setting_page.dart
// 功能說明：讓店主設定是否啟用每日照護紀錄、每天填寫次數
// 🐾 每日照護紀錄設定頁
// 要填寫的照護欄位、照片功能與退房後下載期限。

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';

import '../../../core/models/daily_care_journal_appearance.dart';
import '../../../core/models/daily_care_appearance_preset.dart';
import '../widgets/daily_care_appearance_preset_picker.dart';
import '../widgets/daily_care_field_icon_picker.dart';
import '../../../core/widgets/daily_care_field_icon.dart';
import '../../../core/models/daily_care_journal_layout.dart';
import '../../../core/models/daily_care_offer_quota.dart';
import '../../../core/models/daily_care_paid_plan.dart';
import '../../../core/models/daily_care_report_mode.dart';
import '../../../core/models/daily_care_setting_model.dart';
import '../../../core/models/daycare_settings_model.dart';
import '../../../core/models/platform_media_asset.dart';
import '../../../core/services/daily_care_setting_service.dart';
import '../../../core/services/daycare_enabled.dart';
import '../../../core/services/daycare_settings_service.dart';
import '../../../core/services/shop_room_service.dart';
import '../../../core/services/shop_service.dart';
import '../../../core/widgets/daily_care_illustrations.dart';
import '../../../core/widgets/platform_media_library_scope.dart';
import '../../../core/widgets/shop_task_center_button.dart';
import '../widgets/daily_care_full_journal_preview.dart';
import '../widgets/platform_media_asset_picker.dart';
import '../widgets/store/store_banner_color_field.dart';

// Feature sections retain the original library and private state.
part 'daily_care_setting_page_helpers_data.dart';
part 'daily_care_setting_page_helpers_assets.dart';
part 'daily_care_setting_page_helpers_persistence.dart';
part 'daily_care_setting_page_helpers_content.dart';
part 'daily_care_setting_page_helpers_editor.dart';
part 'daily_care_setting_page_helpers_appearance.dart';
part 'daily_care_setting_page_helpers_preview.dart';
part 'daily_care_setting_page_helpers_cards.dart';
part 'daily_care_setting_page_helpers_rules.dart';
part 'daily_care_setting_page_components.dart';

class DailyCareSettingPage extends StatefulWidget {
  const DailyCareSettingPage({
    super.key,
    required this.shopId,
    this.initialSetting,
    this.shopData,
    this.initialDaycareSettings,
    this.saveOverride,
    this.showTaskCenterButton = true,
  });

  final String shopId;

  /// 測試注入已載入設定，正式頁面不傳，仍從 Firestore 讀取。
  final DailyCareSettingModel? initialSetting;

  /// 測試注入店家資料，正式頁面不傳。
  final Map<String, dynamic>? shopData;

  /// 測試注入安親收費方式。正式頁面不傳，改讀 daycare_settings/main。
  final DaycareSettingsModel? initialDaycareSettings;

  /// 測試取代儲存呼叫，正式頁面不傳。
  final Future<void> Function({
    required DailyCareSettingModel setting,
    required int? expectedRevision,
    required DailyCareSettingSection section,
  })?
  saveOverride;

  /// 正式頁面顯示任務中心。測試可關閉，避免連到 Firebase。
  final bool showTaskCenterButton;

  @override
  State<DailyCareSettingPage> createState() => _DailyCareSettingPageState();
}

class _DailyCareSettingPageState extends State<DailyCareSettingPage>
    with ShopDashboardLeaveAware<DailyCareSettingPage> {
  void _updateSplitState(VoidCallback update) => setState(update);

  Object? _tourLoadError;
  @override
  bool get dashboardHasUnsavedChanges => !_loading && _sectionDirty(_tabIndex);
  @override
  bool get dashboardIsBusy => _saving;
  @override
  Future<bool> dashboardConfirmLeave() async =>
      !_saving && await _onLeaveEditor();
  bool _loading = true;
  bool _saving = false;
  bool _shopDaycareOn = false;
  bool _daycareRoomBased = false;
  bool _daycarePricingReady = false;
  StreamSubscription<Map<String, dynamic>?>? _shopSub;
  DailyCareSettingModel _loaded = const DailyCareSettingModel();

  bool _enabled = false;
  int _sessionCount = 2;
  bool _photoEnabled = true;
  String _stayReportMode = DailyCareReportMode.includedFixed;
  int _stayPhotosIncluded = 3;
  bool _stayAddonUpgradeEnabled = false;
  Map<String, DailyCareOfferQuota> _stayOfferQuotas =
      <String, DailyCareOfferQuota>{};
  bool _daycareEnabled = false;
  int _daycareSessionCount = 1;
  String _daycareReportMode = DailyCareReportMode.includedFixed;
  int _daycarePhotosIncluded = 3;
  bool _daycareAddonUpgradeEnabled = false;
  Map<String, DailyCareOfferQuota> _daycareOfferQuotas =
      <String, DailyCareOfferQuota>{};
  DailyCarePaidPlan _stayPaidPlan = const DailyCarePaidPlan();
  DailyCarePaidPlan _daycarePaidPlan = const DailyCarePaidPlan(
    chargeUnit: DailyCareReportMode.chargePerVisit,
  );
  bool _logoVisible = true;
  String _textColorKey = 'ink';
  String _accentColorKey = 'brown';
  double _iconSize = 18;
  String _iconColorKey = 'brown';
  double _cardRadius = 16;
  double _cardPadding = 12;
  String _journalTemplate = '';
  double _cardGap = 12;
  bool _showCardBorder = true;
  double _photoRadius = 10;
  int _tabIndex = 0;
  int _appearancePane = 0;
  DailyCareAppearancePreset? _inspectedPreset;
  bool _mobileAppearancePreview = false;
  String _contentCategory = 'all';
  bool _previewDaycare = false;
  Map<String, dynamic> _previewShopData = {};
  DailyCareAppearancePreset? _lastAppearancePreset;
  DailyCareSettingModel? _appearanceBeforeTemplate;
  final _appearanceScroll = ScrollController();
  bool _previewPhotos = true;
  bool _previewSingleDay = false;
  bool _previewSingleSession = false;
  DailyCarePreviewPhoneSize _previewPhoneSize =
      DailyCarePreviewPhoneSize.standard;

  String _backgroundType = DailyCareJournalTheme.typeSystem;
  String _backgroundColorKey = DailyCareJournalTheme.colorDefault;
  String _backgroundImageUrl = '';
  String _backgroundImagePath = '';
  String _backgroundImageFit = DailyCareJournalTheme.fitCover;
  String _backgroundImageFade = DailyCareJournalTheme.fadeLight;

  String _pageBackgroundSource = DailyCareJournalTheme.pageSourceSystem;
  String _pageBackgroundAssetId = '';

  String _cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
  String _cardBackgroundPreset = DailyCareJournalTheme.cardPresetNone;
  String _cardBackgroundImageUrl = '';
  String _cardBackgroundImagePath = '';
  String _cardBackgroundImageFit = DailyCareJournalTheme.fitCover;
  String _cardBackgroundImageFade = DailyCareJournalTheme.fadeLight;
  String _cardDefaultSurfaceMode = DailyCareJournalCardStyle.surfaceSolid;
  String _cardDefaultBackgroundAssetId = '';
  DailyCareJournalDisplayFlags _journalDisplay =
      const DailyCareJournalDisplayFlags();
  Map<String, DailyCareJournalCardLayout> _journalCards =
      DailyCareJournalCardLayout.mapFrom(null);
  DailyCareJournalHeaderStyle _journalHeader =
      const DailyCareJournalHeaderStyle();
  String? _expandedJournalCardKey;

  Set<String> _enabledFields = <String>{};

  List<DailyCareCustomField> _customFields = <DailyCareCustomField>[];

  final List<TextEditingController> _sessionLabelControllers =
      List<TextEditingController>.generate(
        3,
        (int index) => TextEditingController(),
      );

  final List<TextEditingController> _daycareLabelControllers =
      List<TextEditingController>.generate(
        3,
        (int index) => TextEditingController(),
      );

  static const List<_CareFieldOption> _fieldOptions = <_CareFieldOption>[
    _CareFieldOption(
      key: 'water',
      label: '飲水',
      icon: Icons.water_drop_outlined,
      inputType: DailyCareReportFormat.condition,
    ),
    _CareFieldOption(
      key: 'dryFood',
      label: '飼料',
      icon: Icons.restaurant_outlined,
      inputType: DailyCareReportFormat.condition,
    ),
    _CareFieldOption(
      key: 'wetFood',
      label: '罐頭',
      icon: Icons.soup_kitchen_outlined,
      inputType: DailyCareReportFormat.condition,
    ),
    _CareFieldOption(
      key: 'snack',
      label: '零食',
      icon: Icons.cookie_outlined,
      inputType: DailyCareReportFormat.condition,
    ),
    _CareFieldOption(
      key: 'stool',
      label: '大便',
      icon: Icons.check_circle_outline,
      inputType: DailyCareReportFormat.condition,
      fixed: true,
    ),
    _CareFieldOption(
      key: 'urine',
      label: '尿尿',
      icon: Icons.check_circle_outline,
      inputType: DailyCareReportFormat.condition,
      fixed: true,
    ),
    _CareFieldOption(
      key: 'wandToy',
      label: '逗貓棒',
      icon: Icons.sports_esports_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'scratchBoard',
      label: '貓抓板',
      icon: Icons.texture,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'jumpPlatform',
      label: '貓跳台',
      icon: Icons.stairs_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'toyBall',
      label: '玩具球',
      icon: Icons.sports_soccer_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'catHouse',
      label: '貓屋',
      icon: Icons.home_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'catnip',
      label: '貓薄荷',
      icon: Icons.eco_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'silverVine',
      label: '木天蓼',
      icon: Icons.local_florist_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'catGrass',
      label: '貓草',
      icon: Icons.grass_outlined,
      inputType: DailyCareReportFormat.yesNo,
    ),
    _CareFieldOption(
      key: 'generalNote',
      label: '整房概況',
      icon: Icons.notes_outlined,
      inputType: DailyCareReportFormat.text,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _syncSessionLabelControllers(_sessionCount);
    _syncDaycareLabelControllers(_daycareSessionCount);
    if (widget.shopData != null) {
      _previewShopData = widget.shopData!;
      _shopDaycareOn = DaycareEnabled.isOn(shop: widget.shopData);
    } else {
      _shopSub = ShopService.instance.streamShop(widget.shopId).listen((
        Map<String, dynamic>? shop,
      ) {
        _previewShopData = shop ?? {};
        final bool on = DaycareEnabled.isOn(shop: shop);
        if (!mounted || on == _shopDaycareOn) {
          return;
        }
        setState(() {
          _shopDaycareOn = on;
        });
      });
    }
    final DaycareSettingsModel? injectedPricing = widget.initialDaycareSettings;
    if (injectedPricing != null) {
      _daycareRoomBased = injectedPricing.isRoomBased;
      _daycarePricingReady = true;
    } else if (widget.shopData != null) {
      _daycareRoomBased = false;
      _daycarePricingReady = true;
    } else {
      unawaited(_loadDaycarePricing());
    }
    _loadSetting();
  }

  @override
  void dispose() {
    _appearanceScroll.dispose();
    _shopSub?.cancel();
    for (final TextEditingController controller in _sessionLabelControllers) {
      controller.dispose();
    }
    for (final TextEditingController controller in _daycareLabelControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static const _contentCategories = <String, String>{
    'all': '全部項目',
    'environment': '環境',
    'toilet': '大小便',
    'food': '飲食飲水',
    'activity': '活動玩樂',
    'relax': '放鬆用品',
    'other': '文字紀錄',
  };

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.sizeOf(context).width >= 900;
    return ShopTourPage(
      id: 'DailyCareSettingPage',
      shopId: widget.shopId,
      ready: !_loading,
      error: _tourLoadError,
      onPoint: (point) async {
        // Read-only tour navigation changes the visible panel only. Keep every
        // draft intact; leaving the actual page still uses _onLeaveEditor.
        if (mounted && !_saving) {
          setState(() {
            _tabIndex = shopTourPanel('DailyCareSettingPage', point);
            if (_tabIndex == 2) _appearancePane = 2;
          });
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) async {
          if (didPop) {
            return;
          }
          final bool leave = await _onLeaveEditor();
          if (leave && context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: PlatformMediaLibraryScope(
          child: HotelAdminScaffold(
            wide: true,
            backgroundColor: const Color(0xFFF7F7F7),
            appBar: AppBar(
              title: const Text('每日照護紀錄設定'),
              actions: widget.showTaskCenterButton
                  ? <Widget>[ShopTaskCenterButton(shopId: widget.shopId)]
                  : const <Widget>[],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: ShopTourAnchor(
                        ids: const [],
                        ready: !_loading,
                        error: _tourLoadError,
                        child: _tabButton(0, '回報規則'),
                      ),
                    ),
                    Expanded(
                      child: ShopTourAnchor(
                        ids: const [],
                        ready: !_loading,
                        error: _tourLoadError,
                        child: _tabButton(1, '照護內容'),
                      ),
                    ),
                    Expanded(
                      child: ShopTourAnchor(
                        ids: const [],
                        ready: !_loading,
                        error: _tourLoadError,
                        child: _tabButton(2, '外觀設定'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: _loading ? null : _saveBar(),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildReportRulesTab(),
                      _buildContentTab(wide),
                      _buildAppearanceTab(wide),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
