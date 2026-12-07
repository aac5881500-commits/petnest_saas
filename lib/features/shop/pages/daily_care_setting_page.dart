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

  Future<void> _loadDaycarePricing() async {
    try {
      final DaycareSettingsModel settings = await DaycareSettingsService
          .instance
          .get(widget.shopId);
      if (!mounted) {
        return;
      }
      setState(() {
        _daycareRoomBased = settings.isRoomBased;
        _daycarePricingReady = true;
      });
    } catch (error) {
      debugPrint('讀取安親收費方式失敗：$error');
      if (!mounted) {
        return;
      }
      setState(() {
        _daycareRoomBased = false;
        _daycarePricingReady = true;
      });
    }
  }

  bool get _daycareModeIncompatible {
    return _daycarePricingReady &&
        !_daycareRoomBased &&
        _daycareEnabled &&
        DailyCareReportMode.normalize(_daycareReportMode) ==
            DailyCareReportMode.includedByOffer;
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

  Future<void> _loadSetting() async {
    final DailyCareSettingModel? injected = widget.initialSetting;
    if (injected != null) {
      _applyLoaded(injected);
      return;
    }

    try {
      final DailyCareSettingModel setting = await DailyCareSettingService
          .instance
          .getSetting(widget.shopId);
      _applyLoaded(setting);
    } catch (e) {
      if (!mounted) return;
      _tourLoadError = e;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('讀取設定失敗：$e')));
    }
  }

  void _applyLoaded(DailyCareSettingModel setting) {
    if (!mounted) return;

    setState(() {
      _loaded = setting;
      _enabled = setting.enabled;
      _sessionCount = setting.sessionCount;
      _photoEnabled = setting.photoEnabled;
      _stayReportMode = setting.stayReportMode;
      _stayPhotosIncluded = setting.stayPhotosIncluded;
      _stayAddonUpgradeEnabled = setting.stayAddonUpgradeEnabled;
      _stayOfferQuotas = _clampedQuotas(setting.stayOfferQuotas);
      _daycareEnabled = setting.daycareEnabled;
      _daycareSessionCount = setting.daycareSessionCount;
      _daycareReportMode = setting.daycareReportMode;
      _daycarePhotosIncluded = setting.daycarePhotosIncluded;
      _daycareAddonUpgradeEnabled = setting.daycareAddonUpgradeEnabled;
      _daycareOfferQuotas = _clampedQuotas(setting.daycareOfferQuotas);
      _stayPaidPlan = _clampedPaidPlan(setting.stayPaidPlan);
      _daycarePaidPlan = _clampedPaidPlan(setting.daycarePaidPlan);
      _logoVisible = setting.logoVisible;
      _textColorKey = setting.textColorKey;
      _accentColorKey = setting.accentColorKey;
      _iconSize = setting.iconSize;
      _iconColorKey = setting.iconColorKey;
      _cardRadius = setting.cardRadius;
      _cardPadding = setting.cardPadding;
      _journalTemplate = setting.journalTemplate;
      _cardGap = setting.cardGap;
      _showCardBorder = setting.showCardBorder;
      _photoRadius = setting.photoRadius;
      _enabledFields = setting.enabledFields.toSet();
      _customFields = List<DailyCareCustomField>.from(setting.customFields);
      _backgroundType = setting.backgroundType;
      _backgroundColorKey = setting.backgroundColorKey;
      _backgroundImageUrl = setting.backgroundImageUrl;
      _backgroundImagePath = setting.backgroundImagePath;
      _backgroundImageFit = setting.backgroundImageFit;
      _backgroundImageFade = setting.backgroundImageFade;
      _pageBackgroundSource = setting.pageBackgroundSource.trim().isEmpty
          ? setting.resolvedPageBackgroundSource
          : setting.pageBackgroundSource;
      _pageBackgroundAssetId = setting.pageBackgroundAssetId;
      _cardBackgroundType = setting.cardBackgroundType;
      _cardBackgroundPreset = setting.cardBackgroundPreset;
      _cardBackgroundImageUrl = setting.cardBackgroundImageUrl;
      _cardBackgroundImagePath = setting.cardBackgroundImagePath;
      _cardBackgroundImageFit = setting.cardBackgroundImageFit;
      _cardBackgroundImageFade = setting.cardBackgroundImageFade;
      _cardDefaultSurfaceMode = setting.cardDefaultSurfaceMode.trim().isEmpty
          ? DailyCareJournalCardStyle.surfaceSolid
          : setting.cardDefaultSurfaceMode;
      _cardDefaultBackgroundAssetId = setting.cardDefaultBackgroundAssetId;
      _journalDisplay = setting.journalDisplay;
      _journalCards = setting.resolvedJournalCards;
      _journalHeader = setting.journalHeader;
      _syncSessionLabelControllers(
        setting.sessionCount,
        labels: setting.resolvedSessionLabels(),
      );
      _syncDaycareLabelControllers(
        setting.daycareSessionCount,
        labels: setting.resolvedDaycareSessionLabels(),
      );
      _loading = false;
    });
  }

  Stream<Map<String, dynamic>?> _shopStream() {
    final Map<String, dynamic>? shopData = widget.shopData;
    if (shopData != null) {
      return Stream<Map<String, dynamic>?>.value(shopData);
    }
    return ShopService.instance.streamShop(widget.shopId);
  }

  void _syncDaycareLabelControllers(int sessionCount, {List<String>? labels}) {
    final List<String> defaults = DailyCareSettingModel.defaultSessionLabels(
      sessionCount,
    );
    for (int index = 0; index < _daycareLabelControllers.length; index++) {
      if (labels != null &&
          index < labels.length &&
          labels[index].trim().isNotEmpty) {
        _daycareLabelControllers[index].text = labels[index];
      } else if (_daycareLabelControllers[index].text.trim().isEmpty) {
        _daycareLabelControllers[index].text =
            defaults[index < defaults.length ? index : 0];
      }
    }
  }

  void _syncSessionLabelControllers(int sessionCount, {List<String>? labels}) {
    final List<String> defaults = DailyCareSettingModel.defaultSessionLabels(
      sessionCount,
    );
    for (int index = 0; index < _sessionLabelControllers.length; index++) {
      if (index < sessionCount) {
        final String next = labels != null && index < labels.length
            ? labels[index]
            : _sessionLabelControllers[index].text.trim().isNotEmpty
            ? _sessionLabelControllers[index].text.trim()
            : defaults[index];
        _sessionLabelControllers[index].text = next;
      } else if (_sessionLabelControllers[index].text.trim().isEmpty) {
        final List<String> three = DailyCareSettingModel.defaultSessionLabels(
          3,
        );
        _sessionLabelControllers[index].text = three[index];
      }
    }
  }

  List<String> _readSessionLabels() {
    return List<String>.generate(
      3,
      (int index) => _sessionLabelControllers[index].text.trim(),
    );
  }

  List<String> _readDaycareSessionLabels() {
    return List<String>.generate(
      3,
      (int index) => _daycareLabelControllers[index].text.trim(),
    );
  }

  int _requiredStayLabelCount() {
    if (!_enabled) {
      return 0;
    }
    if (_stayReportMode == DailyCareReportMode.includedFixed) {
      return _sessionCount.clamp(0, 3).toInt();
    }
    if (_stayReportMode == DailyCareReportMode.paidAddon) {
      return _boundedReports(_stayPaidPlan.reports);
    }
    return 0;
  }

  int _requiredDaycareLabelCount() {
    if (!_daycareEnabled) {
      return 0;
    }
    if (_daycareReportMode == DailyCareReportMode.includedFixed) {
      return _daycareSessionCount.clamp(0, 3).toInt();
    }
    if (_daycareReportMode == DailyCareReportMode.paidAddon) {
      return _boundedReports(_daycarePaidPlan.reports);
    }
    return 0;
  }

  String? _sessionLabelValidationMessage() {
    final List<String> stayLabels = _readSessionLabels();
    final int stayRequired = _requiredStayLabelCount();
    for (int index = 0; index < stayRequired; index++) {
      if (stayLabels[index].isEmpty) {
        return '住宿第 ${index + 1} 場名稱不可空白';
      }
    }

    if (!_shopDaycareOn) {
      return null;
    }
    final List<String> daycareLabels = _readDaycareSessionLabels();
    final int daycareRequired = _requiredDaycareLabelCount();
    for (int index = 0; index < daycareRequired; index++) {
      if (daycareLabels[index].isEmpty) {
        return '安親第 ${index + 1} 場名稱不可空白';
      }
    }
    return null;
  }

  int _boundedReports(int reports) {
    if (reports < 1) {
      return 1;
    }
    if (reports > DailyCareReportMode.maxSessions) {
      return DailyCareReportMode.maxSessions;
    }
    return reports;
  }

  DailyCarePaidPlan _clampedPaidPlan(DailyCarePaidPlan plan) {
    return plan.copyWith(reports: _boundedReports(plan.reports));
  }

  DailyCareOfferQuota _clampedQuota(DailyCareOfferQuota quota) {
    int reports = quota.reports;
    if (reports < 0) {
      reports = 0;
    } else if (reports > DailyCareReportMode.maxSessions) {
      reports = DailyCareReportMode.maxSessions;
    }
    return DailyCareOfferQuota(
      configured: quota.configured,
      reports: reports,
      sessionLabels: quota.sessionLabels,
    );
  }

  Map<String, DailyCareOfferQuota> _clampedQuotas(
    Map<String, DailyCareOfferQuota> quotas,
  ) {
    return quotas.map(
      (String key, DailyCareOfferQuota quota) =>
          MapEntry<String, DailyCareOfferQuota>(key, _clampedQuota(quota)),
    );
  }

  List<String> _labelsForReports(
    int reports,
    List<TextEditingController> controllers,
  ) {
    final int count = _boundedReports(reports);
    final int safeCount = count > controllers.length
        ? controllers.length
        : count;
    return List<String>.generate(
      safeCount,
      (int index) => controllers[index].text.trim(),
    );
  }

  DailyCareSettingModel _draftSetting() {
    final List<String> sessionLabels = _readSessionLabels();

    String backgroundType = DailyCareJournalTheme.typeSystem;
    if (_pageBackgroundSource == DailyCareJournalTheme.pageSourceColor) {
      backgroundType = DailyCareJournalTheme.typeColor;
    } else if (_pageBackgroundSource ==
            DailyCareJournalTheme.pageSourceSystem &&
        _backgroundType == DailyCareJournalTheme.typeImage &&
        _pageBackgroundAssetId.isEmpty) {
      backgroundType = DailyCareJournalTheme.typeImage;
    }

    String cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
    if (_cardDefaultSurfaceMode == DailyCareJournalCardStyle.surfaceSolid &&
        _cardBackgroundType == DailyCareJournalTheme.cardTypePreset) {
      cardBackgroundType = DailyCareJournalTheme.cardTypePreset;
    }

    return DailyCareSettingModel(
      enabled: _enabled,
      sessionCount: _sessionCount,
      sessionLabels: sessionLabels,
      enabledFields: DailyCareReportFormat.persistableEnabledFields(
        _enabledFields,
      ),
      customFields: _customFields,
      photoEnabled: _photoEnabled,
      stayReportMode: _stayReportMode,
      stayPhotosIncluded: _stayPhotosIncluded,
      stayAddonUpgradeEnabled: _stayAddonUpgradeEnabled,
      stayOfferQuotas: _clampedQuotas(_stayOfferQuotas),
      stayPaidPlan: _clampedPaidPlan(_stayPaidPlan).copyWith(
        sessionLabels: _labelsForReports(
          _stayPaidPlan.reports,
          _sessionLabelControllers,
        ),
      ),
      daycarePaidPlan: _clampedPaidPlan(_daycarePaidPlan).copyWith(
        sessionLabels: _labelsForReports(
          _daycarePaidPlan.reports,
          _daycareLabelControllers,
        ),
      ),
      logoVisible: _logoVisible,
      textColorKey: _textColorKey,
      accentColorKey: _accentColorKey,
      iconSize: _iconSize,
      iconColorKey: _iconColorKey,
      categoryIcons: _loaded.categoryIcons,
      cardRadius: _cardRadius,
      cardPadding: _cardPadding,
      journalTemplate: _journalTemplate,
      cardGap: _cardGap,
      showCardBorder: _showCardBorder,
      photoRadius: _photoRadius,
      daycareEnabled: _daycareEnabled,
      daycareSessionCount: _daycareSessionCount,
      daycareSessionLabels: _readDaycareSessionLabels(),
      daycareReportMode: _daycareReportMode,
      daycarePhotosIncluded: _daycarePhotosIncluded,
      daycareAddonUpgradeEnabled: _daycareAddonUpgradeEnabled,
      daycareOfferQuotas: _clampedQuotas(_daycareOfferQuotas),
      revision: _loaded.revision,
      downloadHoursAfterCheckout: 24,
      backgroundType: backgroundType,
      backgroundColorKey: _backgroundColorKey,
      backgroundImageUrl: _backgroundImageUrl,
      backgroundImagePath: _backgroundImagePath,
      backgroundImageFit: _backgroundImageFit,
      backgroundImageFade: _backgroundImageFade,
      pageBackgroundSource: _pageBackgroundSource,
      pageBackgroundAssetId: _pageBackgroundAssetId,
      cardBackgroundType: cardBackgroundType,
      cardBackgroundPreset: _cardBackgroundPreset,
      cardBackgroundImageUrl: _cardBackgroundImageUrl,
      cardBackgroundImagePath: _cardBackgroundImagePath,
      cardBackgroundImageFit: _cardBackgroundImageFit,
      cardBackgroundImageFade: _cardBackgroundImageFade,
      cardDefaultSurfaceMode: _cardDefaultSurfaceMode,
      cardDefaultBackgroundAssetId: _cardDefaultBackgroundAssetId,
      journalDisplay: _journalDisplay.copyWith(
        showRoomOrOffer: true,
        showPetNames: true,
        showServiceDate: true,
        showFilledTime: true,
      ),
      journalCards: _journalCards,
      journalHeader: _journalHeader,
    );
  }

  DailyCareSettingModel _previewSetting() {
    return _draftSetting();
  }

  Future<void> _pickPageAsset() async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCarePage,
      selectedId: _pageBackgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    setState(() {
      _pageBackgroundSource = DailyCareJournalTheme.pageSourceLibrary;
      _pageBackgroundAssetId = asset.id;
      _backgroundType = DailyCareJournalTheme.typeSystem;
    });
  }

  Future<void> _pickDefaultCardAsset() async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareCard,
      selectedId: _cardDefaultBackgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    setState(() {
      _cardDefaultSurfaceMode = DailyCareJournalCardStyle.surfaceLibrary;
      _cardDefaultBackgroundAssetId = asset.id;
      _cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
    });
  }

  Future<void> _pickCardIconFor(DailyCareJournalCardLayout item) async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareIcon,
      selectedId: item.iconAssetId,
    );
    if (asset == null) {
      return;
    }
    setState(() {
      _patchCard(item.copyWith(iconAssetId: asset.id));
    });
  }

  Widget _cardTitleIconEditor(DailyCareJournalCardLayout item) {
    final DailyCareTitleIconResolution resolved =
        DailyCareJournalAppearance.resolveTitleIcon(
          item,
          assetLookup: (String id) =>
              PlatformMediaLibraryScope.lookup(context, id),
        );
    final bool invalid = resolved.status == DailyCareTitleIconStatus.invalid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DailyCareTitleIcon(
              layout: item,
              color: DailyCareInk.dark,
              size: 22,
            ),
            if (!invalid)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  resolved.statusLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ),
          ],
        ),
        if (invalid)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFF4E5),
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  '原選擇的小圖示已不可使用，目前顯示預設圖示',
                  style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () => _pickCardIconFor(item),
              icon: const Icon(Icons.collections_outlined),
              label: Text(
                item.iconAssetId.isEmpty
                    ? '從圖庫選擇'
                    : (invalid ? '重新選擇' : '更換圖示'),
              ),
            ),
            if (item.iconAssetId.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _patchCard(item.copyWith(iconAssetId: ''));
                  });
                },
                child: const Text('使用預設圖示'),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickCardAssetFor(DailyCareJournalCardLayout item) async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareCard,
      selectedId: item.backgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    setState(() {
      _patchCard(
        item.copyWith(
          surfaceMode: DailyCareJournalCardStyle.surfaceLibrary,
          backgroundAssetId: asset.id,
          backgroundSource: DailyCareJournalCardStyle.backgroundFollow,
        ),
      );
    });
  }

  Future<bool> _save({
    String successMessage = '每日照護紀錄設定已儲存',
    DailyCareSettingSection section = DailyCareSettingSection.all,
  }) async {
    if (_saving) return false;

    if (_enabled && _enabledFields.isEmpty && _tabIndex == 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請至少選擇一個照護紀錄欄位')));
      return false;
    }

    final String? labelError = _sessionLabelValidationMessage();
    if (labelError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(labelError)));
      return false;
    }

    final DailyCareSettingModel setting = _draftSetting();
    final DailyCareSettingSection resolvedSection =
        section == DailyCareSettingSection.all
        ? _sectionForTab(_tabIndex)
        : section;
    final bool rulesSection =
        resolvedSection == DailyCareSettingSection.rules ||
        resolvedSection == DailyCareSettingSection.all;
    if (rulesSection && !_daycarePricingReady) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('正在確認安親收費方式，請稍後再儲存')));
      return false;
    }
    if (rulesSection &&
        DailyCareSettingService.daycareReportModeIncompatible(
          setting: setting,
          daycareRoomBased: _daycareRoomBased,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            DailyCareSettingService.incompatibleDaycareReportMessage,
          ),
        ),
      );
      return false;
    }

    setState(() {
      _saving = true;
    });

    try {
      final Future<void> Function({
        required DailyCareSettingModel setting,
        required int? expectedRevision,
        required DailyCareSettingSection section,
      })?
      saveOverride = widget.saveOverride;
      if (saveOverride != null) {
        await saveOverride(
          setting: setting,
          expectedRevision: _loaded.revision,
          section: resolvedSection,
        );
        if (mounted) {
          setState(() {
            _loaded = setting.copyWith(revision: _loaded.revision + 1);
          });
        }
      } else {
        await DailyCareSettingService.instance.saveSetting(
          shopId: widget.shopId,
          setting: setting,
          expectedRevision: _loaded.revision,
          section: resolvedSection,
          daycareRoomBased: _daycareRoomBased,
        );
        final DailyCareSettingModel stored = await DailyCareSettingService
            .instance
            .getSetting(widget.shopId);
        if (mounted) {
          setState(() {
            _loaded = stored;
          });
        }
      }

      if (!mounted) return true;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
      return true;
    } catch (e, stack) {
      DailyCareSaveErrorProbe.debugLog(
        'DailyCareSetting page save failed '
        'section=$resolvedSection expectedRevision=${_loaded.revision}',
        e,
        stack,
      );
      if (!mounted) return false;
      final String message = DailyCareSettingSaveException.fromError(e).message;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  DailyCareSettingSection _sectionForTab(int index) {
    switch (index) {
      case 1:
        return DailyCareSettingSection.content;
      case 2:
        return DailyCareSettingSection.appearance;
      default:
        return DailyCareSettingSection.rules;
    }
  }

  Map<String, dynamic> _paidPlanRules(DailyCarePaidPlan plan) {
    // 場次名稱由共用名稱欄位比對，避免舊資料未存方案名稱而誤報變更。
    return Map<String, dynamic>.from(plan.toMap())..remove('sessionLabels');
  }

  bool _sectionDirty(int index) {
    final DailyCareSettingModel draft = _draftSetting();
    switch (_sectionForTab(index)) {
      case DailyCareSettingSection.rules:
        return draft.enabled != _loaded.enabled ||
            draft.sessionCount != _loaded.sessionCount ||
            draft.toMap()['sessionLabels'].toString() !=
                _loaded.toMap()['sessionLabels'].toString() ||
            draft.stayReportMode != _loaded.stayReportMode ||
            _paidPlanRules(draft.stayPaidPlan).toString() !=
                _paidPlanRules(_loaded.stayPaidPlan).toString() ||
            draft.daycareEnabled != _loaded.daycareEnabled ||
            draft.daycareReportMode != _loaded.daycareReportMode ||
            draft.photoEnabled != _loaded.photoEnabled;
      case DailyCareSettingSection.content:
        return draft.enabledFields.toString() !=
                _loaded.enabledFields.toString() ||
            draft.customFields.map((e) => e.toMap()).toList().toString() !=
                _loaded.customFields.map((e) => e.toMap()).toList().toString();
      case DailyCareSettingSection.appearance:
        return DailyCareAppearancePreset.appearanceSignature(draft) !=
            DailyCareAppearancePreset.appearanceSignature(_loaded);
      case DailyCareSettingSection.all:
        return true;
    }
  }

  Future<void> _requestTab(int next) async {
    if (next == _tabIndex) {
      return;
    }
    if (!_sectionDirty(_tabIndex)) {
      setState(() {
        _tabIndex = next;
      });
      return;
    }
    final String? action = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('有尚未儲存的變更'),
          content: const Text('要先儲存目前分頁，還是放棄變更再前往？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('放棄變更並前往'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('儲存並前往'),
            ),
          ],
        );
      },
    );
    if (action == 'save') {
      final bool ok = await _save(section: _sectionForTab(_tabIndex));
      if (ok && mounted) {
        setState(() {
          _tabIndex = next;
        });
      }
    } else if (action == 'discard') {
      await _loadSetting();
      if (mounted) {
        setState(() {
          _tabIndex = next;
        });
      }
    }
  }

  Future<bool> _onLeaveEditor() async {
    if (!_sectionDirty(_tabIndex)) {
      return true;
    }
    final String? action = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('有尚未儲存的變更'),
          content: const Text('離開前要儲存、放棄，還是繼續編輯？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('繼續編輯'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('放棄變更'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('儲存'),
            ),
          ],
        );
      },
    );
    if (action == 'save') {
      return _save(section: _sectionForTab(_tabIndex));
    }
    return action == 'discard';
  }

  Future<void> _pickCustomFieldIcon(DailyCareCustomField field) async {
    final selected = await showDialog<DailyCareCustomField>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DailyCareFieldIconPicker(shopId: widget.shopId, field: field),
    );
    if (selected == null || !mounted) return;
    setState(
      () => _customFields = _customFields
          .map((item) => item.id == field.id ? selected : item)
          .toList(),
    );
  }

  Future<void> _showAddCustomFieldDialog(String category) async {
    if (category == 'food' || category == 'toilet') {
      return;
    }
    final TextEditingController nameController = TextEditingController();

    String inputType = 'yesNo';

    final DailyCareCustomField? result = await showDialog<DailyCareCustomField>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('新增自訂照護項目'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '項目名稱',
                      hintText: '例如：吃藥、梳毛、精神狀況',
                      helperText: '新增後可點項目旁的圖示設定，或上傳自己的小圖。',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: inputType,
                    decoration: const InputDecoration(
                      labelText: '填寫方式',
                      border: OutlineInputBorder(),
                    ),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem(value: 'yesNo', child: Text('有 / 無')),
                      DropdownMenuItem(
                        value: 'amount',
                        child: Text('無 / 少 / 一般 / 多'),
                      ),
                      DropdownMenuItem(
                        value: 'condition',
                        child: Text('正常 / 偏少 / 偏多 / 異常'),
                      ),
                      DropdownMenuItem(value: 'text', child: Text('自由文字')),
                    ],
                    onChanged: (String? value) {
                      if (value == null) return;

                      setDialogState(() {
                        inputType = value;
                      });
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    final String name = nameController.text.trim();

                    if (name.isEmpty) {
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      DailyCareCustomField(
                        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                        label: name,
                        category: category,
                        inputType: inputType,
                      ),
                    );
                  },
                  child: const Text('新增'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    if (result == null || !mounted) return;

    setState(() {
      _customFields.add(result);
    });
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
  String get _sectionName => const ['回報規則', '照護內容', '外觀設定'][_tabIndex];

  Widget _sectionIntro(int index) {
    final dirty = _sectionDirty(index);
    final titles = ['先訂好提供方式', '決定要記錄的內容', '選一款照護日誌外觀'];
    final descriptions = [
      '住宿、安親與照片規則集中管理，依原本方案計價。',
      '分類選擇照護項目，固定紀錄保留，自訂項目也在這裡管理。',
      '快速套用後仍可逐項微調；尚未儲存的外觀不會影響客戶。',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              [
                Icons.rule_outlined,
                Icons.checklist_outlined,
                Icons.palette_outlined,
              ][index],
              color: const Color(0xFF3D6F9F),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[index],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descriptions[index],
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF596B7C),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dirty ? '本頁有尚未儲存的調整' : '本頁與已載入設定一致',
                  style: TextStyle(
                    fontSize: 11,
                    color: dirty
                        ? const Color(0xFFAC5B1D)
                        : const Color(0xFF557268),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulesAtAGlance(bool daycare) {
    String summary(
      bool enabled,
      String mode,
      int reports,
      DailyCarePaidPlan paid,
    ) {
      if (!enabled) return '尚未啟用';
      return switch (DailyCareReportMode.normalize(mode)) {
        DailyCareReportMode.paidAddon => '付費加購・${paid.reports} 場回報',
        DailyCareReportMode.includedByOffer => '依房型提供',
        _ => '固定提供・每日 $reports 場',
      };
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.hotel_outlined, size: 17),
          label: Text(
            '住宿：${summary(_enabled, _stayReportMode, _sessionCount, _stayPaidPlan)}',
          ),
        ),
        if (daycare)
          Chip(
            avatar: const Icon(Icons.wb_sunny_outlined, size: 17),
            label: Text(
              '安親：${summary(_daycareEnabled, _daycareReportMode, _daycareSessionCount, _daycarePaidPlan)}',
            ),
          ),
        Chip(
          avatar: const Icon(Icons.photo_outlined, size: 17),
          label: Text(_photoEnabled ? '回報照片已啟用' : '回報照片未啟用'),
        ),
      ],
    );
  }

  void _setAppearanceDraft(DailyCareSettingModel value) {
    _logoVisible = value.logoVisible;
    _textColorKey = value.textColorKey;
    _accentColorKey = value.accentColorKey;
    _iconSize = value.iconSize;
    _iconColorKey = value.iconColorKey;
    _cardRadius = value.cardRadius;
    _cardPadding = value.cardPadding;
    _journalTemplate = value.journalTemplate;
    _cardGap = value.cardGap;
    _showCardBorder = value.showCardBorder;
    _photoRadius = value.photoRadius;
    _backgroundType = value.backgroundType;
    _backgroundColorKey = value.backgroundColorKey;
    _backgroundImageUrl = value.backgroundImageUrl;
    _backgroundImagePath = value.backgroundImagePath;
    _backgroundImageFit = value.backgroundImageFit;
    _backgroundImageFade = value.backgroundImageFade;
    _pageBackgroundSource = value.resolvedPageBackgroundSource;
    _pageBackgroundAssetId = value.pageBackgroundAssetId;
    _cardBackgroundType = value.cardBackgroundType;
    _cardBackgroundPreset = value.cardBackgroundPreset;
    _cardBackgroundImageUrl = value.cardBackgroundImageUrl;
    _cardBackgroundImagePath = value.cardBackgroundImagePath;
    _cardBackgroundImageFit = value.cardBackgroundImageFit;
    _cardBackgroundImageFade = value.cardBackgroundImageFade;
    _cardDefaultSurfaceMode = value.resolvedCardDefaultSurfaceMode;
    _cardDefaultBackgroundAssetId = value.cardDefaultBackgroundAssetId;
    _journalDisplay = value.journalDisplay;
    _journalCards = value.resolvedJournalCards;
    _journalHeader = value.journalHeader;
  }

  void _applyAppearanceTemplate(DailyCareAppearancePreset preset) {
    if (_saving) return;
    final before = _previewSetting();
    setState(() {
      _appearanceBeforeTemplate = before;
      _setAppearanceDraft(preset.apply(before));
      _lastAppearancePreset = preset;
      _inspectedPreset = null;
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  Future<void> _previewAppearanceTemplate(
    DailyCareAppearancePreset preset,
  ) async {
    setState(() {
      _inspectedPreset = preset;
      _mobileAppearancePreview = true;
    });
  }

  Widget _appearanceOverview() {
    final match = matchingDailyCareAppearance(_previewSetting());
    return _SettingCard(
      title: '快速模板',
      subtitle: '點選同頁預覽，套用只改底板與排版。此處為示範資料；正式回報顯示實際填寫內容與照片。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '目前外觀：${match?.name ?? (_lastAppearancePreset == null ? '自訂外觀' : '${_lastAppearancePreset!.name}・已微調')}',
            key: const Key('daily-care-appearance-status'),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF3D6F9F),
            ),
          ),
          const SizedBox(height: 12),
          DailyCareAppearancePresetPicker(
            setting: _previewSetting(),
            selectedId:
                _inspectedPreset?.id ??
                matchingDailyCareAppearance(_previewSetting())?.id ??
                '',
            enabled: !_saving,
            onPreview: _previewAppearanceTemplate,
            onApply: _applyAppearanceTemplate,
          ),
          if (_appearanceBeforeTemplate != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton.icon(
                key: const Key('undo-daily-care-template'),
                icon: const Icon(Icons.undo),
                label: const Text('還原套用前外觀'),
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _setAppearanceDraft(_appearanceBeforeTemplate!);
                        _appearanceBeforeTemplate = null;
                        _lastAppearancePreset = null;
                      }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _appearanceGeometryCard() => _SettingCard(
    title: '卡片形狀與留白',
    subtitle: '套用到客戶日誌與這裡的即時預覽。',
    child: Column(
      children: [
        for (final item in [
          ('卡片圓角', _cardRadius, 8.0, 28.0),
          ('卡片內距', _cardPadding, 8.0, 20.0),
          ('卡片間距', _cardGap, 4.0, 24.0),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.$1} ${item.$2.round()}'),
              Slider(
                key: ValueKey('daily-care-geometry-${item.$1}'),
                value: item.$2,
                min: item.$3,
                max: item.$4,
                onChanged: _saving
                    ? null
                    : (v) => setState(() {
                        switch (item.$1) {
                          case '卡片圓角':
                            _cardRadius = v;
                          case '卡片內距':
                            _cardPadding = v;
                          default:
                            _cardGap = v;
                        }
                      }),
              ),
            ],
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('顯示卡片細框線'),
          value: _showCardBorder,
          onChanged: _saving
              ? null
              : (v) => setState(() => _showCardBorder = v),
        ),
      ],
    ),
  );

  Widget _formatHint(String inputType) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEF4),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          DailyCareReportFormat.hintOf(inputType),
          style: const TextStyle(
            fontSize: 11,
            height: 1.3,
            color: Color(0xFF4A5B6B),
          ),
        ),
      ),
    );
  }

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
          child: Scaffold(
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

  Widget _saveBar() => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double barWidth = constraints.maxWidth > 1280
            ? 1280
            : constraints.maxWidth;
        final double buttonWidth = barWidth > 32 ? barWidth - 32 : barWidth;
        return Align(
          heightFactor: 1,
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: buttonWidth,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onPressed: _saving
                    ? null
                    : () => _save(section: _sectionForTab(_tabIndex)),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? '儲存中...' : '確認儲存此分頁',
                  textAlign: TextAlign.center,
                  semanticsLabel: '儲存$_sectionName',
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _tabButton(int index, String label) {
    final bool selected = _tabIndex == index;
    return InkWell(
      onTap: () => _requestTab(index),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? const Color(0xFF3D6F9F) : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? const Color(0xFF3D6F9F) : Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildReportRulesTab() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _shopStream(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<Map<String, dynamic>?> shopSnap,
          ) {
            final bool showDaycare = DaycareEnabled.isOn(shop: shopSnap.data);
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double viewport = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 1280;
                final double contentWidth = viewport > 1280 ? 1280 : viewport;
                final bool twoColumn = showDaycare && viewport >= 1000;
                final Widget stay = ShopTourAnchor(
                  ids: const [
                    'DailyCareSettingPage.0',
                    'DailyCareSettingPage.1',
                  ],
                  child: _buildStayRuleCard(),
                );
                final Widget daycare = showDaycare
                    ? _buildDaycareRuleCard()
                    : const SizedBox.shrink();
                final Widget rules = twoColumn
                    ? Row(
                        key: const Key('daily-care-rules-columns'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: stay),
                          const SizedBox(width: 18),
                          Expanded(child: daycare),
                        ],
                      )
                    : Column(
                        children: <Widget>[
                          stay,
                          if (showDaycare) ...<Widget>[
                            const SizedBox(height: 16),
                            daycare,
                          ],
                        ],
                      );
                final double height = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : 640;
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: contentWidth,
                    height: height,
                    child: ListView(
                      key: const Key('daily-care-rules-list'),
                      padding: const EdgeInsets.all(16),
                      children: <Widget>[
                        _sectionIntro(0),
                        const SizedBox(height: 12),
                        _rulesAtAGlance(showDaycare),
                        const SizedBox(height: 16),
                        rules,
                        const SizedBox(height: 16),
                        ShopTourAnchor(
                          ids: const ['DailyCareSettingPage.3'],
                          child: _buildPhotoRuleCard(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
    );
  }

  Widget _buildPhotoRuleCard() {
    return _SettingCard(
      title: '照片與保存',
      subtitle: '回報照片與保存期限由平台規則決定。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用回報照片'),
            value: _photoEnabled,
            onChanged: (bool value) {
              setState(() {
                _photoEnabled = value;
              });
            },
          ),
          const Text('每場最多 3 張'),
          const SizedBox(height: 6),
          const Text('照片於服務實際結束後保留 24 小時'),
          const SizedBox(height: 6),
          const Text('到期自動清除'),
          const SizedBox(height: 6),
          const Text('照護紀錄將持續保留，僅照片會於保存期限結束後自動清除。'),
        ],
      ),
    );
  }

  Widget _buildContentTab(bool wide) {
    final Widget settings = ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _sectionIntro(1),
        const SizedBox(height: 12),
        const Text(
          '場次數量與名稱請在「回報規則」設定。此頁只編輯顧客日誌會出現的照護項目。',
          style: TextStyle(height: 1.4),
        ),
        const SizedBox(height: 12),
        Text(
          '已選 ${_enabledFields.length + _customFields.length} 項自選紀錄・另有 4 項固定紀錄',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in _contentCategories.entries)
              ChoiceChip(
                key: ValueKey('daily-care-content-${entry.key}'),
                label: Text(entry.value),
                selected: _contentCategory == entry.key,
                onSelected: (_) => setState(() => _contentCategory = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ShopTourAnchor(
          ids: const ['DailyCareSettingPage.2'],
          child: _buildFieldsCard(),
        ),
        if (!wide) ...<Widget>[
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => _openMobilePreview(),
            child: const Text('預覽照護日誌'),
          ),
        ],
      ],
    );
    return _splitEditor(wide: wide, settings: settings);
  }

  Widget _buildAppearanceTab(bool wide) {
    final settings = ListView(
      key: const Key('daily-care-appearance-list'),
      controller: _appearanceScroll,
      padding: EdgeInsets.all(wide ? 24 : 12),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in const {
              0: '快速模板',
              1: '背景與留白',
              2: '標題與照片',
              3: '分類版面',
            }.entries)
              ChoiceChip(
                key: ValueKey('daily-care-appearance-tab-${entry.key}'),
                label: Text(entry.value),
                selected: _appearancePane == entry.key,
                onSelected: (_) {
                  if (_appearanceScroll.hasClients) _appearanceScroll.jumpTo(0);
                  setState(() => _appearancePane = entry.key);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_appearancePane == 0) _appearanceOverview(),
        if (_appearancePane == 1) ...[
          _buildAppearanceCard(pageOnly: true),
          const SizedBox(height: 12),
          _appearanceGeometryCard(),
        ],
        if (_appearancePane == 2) ...[
          ShopTourAnchor(
            ids: const ['DailyCareSettingPage.4'],
            child: _logoAndTypeCard(),
          ),
          const SizedBox(height: 12),
          _headerDisplayCard(),
          const SizedBox(height: 12),
          _headerAppearanceCard(_previewSetting()),
        ],
        if (_appearancePane == 3) _buildAppearanceCard(),
      ],
    );
    if (wide) {
      return Row(
        children: [
          SizedBox(
            width: MediaQuery.sizeOf(context).width >= 1400 ? 490 : 400,
            child: _desktopPreviewPane(),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: settings),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('care-mobile-templates'),
                  label: const Text('模板與設定'),
                  selected: !_mobileAppearancePreview,
                  onSelected: (_) =>
                      setState(() => _mobileAppearancePreview = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('care-mobile-canvas'),
                  label: const Text('即時預覽'),
                  selected: _mobileAppearancePreview,
                  onSelected: (_) =>
                      setState(() => _mobileAppearancePreview = true),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _mobileAppearancePreview ? _desktopPreviewPane() : settings,
        ),
      ],
    );
  }

  Widget _splitEditor({required bool wide, required Widget settings}) {
    if (!wide) {
      return settings;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: _desktopPreviewPane()),
        const VerticalDivider(width: 1),
        Expanded(child: settings),
      ],
    );
  }

  Widget _desktopPreviewPane() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _shopStream(),
      builder:
          (BuildContext context, AsyncSnapshot<Map<String, dynamic>?> snap) {
            if (snap.data != null) _previewShopData = snap.data!;
            final String shopName =
                (snap.data?['name'] ?? snap.data?['shopName'] ?? '')
                    .toString()
                    .trim();
            final String shopLogo = (snap.data?['logoUrl'] ?? '')
                .toString()
                .trim();
            return _desktopPreviewBody(shopName: shopName, shopLogo: shopLogo);
          },
    );
  }

  Widget _desktopPreviewBody({
    required String shopName,
    required String shopLogo,
  }) {
    final DailyCareSettingModel preview = _previewSetting();
    if (_tabIndex == 2) {
      final candidate = _inspectedPreset?.apply(preview) ?? preview;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '回報編排畫布',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  _inspectedPreset == null
                      ? '示意資料・套用後記得儲存'
                      : '預覽 ${_inspectedPreset!.name}・尚未套用',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6, bottom: 4),
                  child: Text(
                    '已送出的回報保留原版型；儲存後的新外觀套用於尚未送出的回報。',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    FilterChip(
                      label: Text(_previewPhotos ? '有照片' : '無照片'),
                      selected: _previewPhotos,
                      onSelected: (v) => setState(() => _previewPhotos = v),
                    ),
                    if (_shopDaycareOn)
                      FilterChip(
                        label: const Text('安親示意'),
                        selected: _previewDaycare,
                        onSelected: (v) => setState(() => _previewDaycare = v),
                      ),
                    if (_inspectedPreset != null)
                      TextButton(
                        onPressed: () =>
                            setState(() => _inspectedPreset = null),
                        child: const Text('取消預覽'),
                      ),
                    if (_inspectedPreset != null)
                      FilledButton.tonal(
                        onPressed: () =>
                            _applyAppearanceTemplate(_inspectedPreset!),
                        child: const Text('套用此模板'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: DailyCareFullJournalPreview(
                  key: const ValueKey('care-inline-canvas'),
                  setting: candidate,
                  isDaycare: _previewDaycare,
                  sessionLabels: const [],
                  sessionIndex: 0,
                  showPhotos: _previewPhotos,
                  canvasOnly: true,
                  shopName: shopName,
                  shopLogoUrl: shopLogo,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ChoiceChip(
                label: const Text('住宿示意'),
                selected: !_previewDaycare,
                onSelected: (_) => setState(() => _previewDaycare = false),
              ),
              if (_shopDaycareOn)
                ChoiceChip(
                  label: const Text('安親示意'),
                  selected: _previewDaycare,
                  onSelected: (_) => setState(() => _previewDaycare = true),
                ),
              for (final DailyCarePreviewPhoneSize phone
                  in DailyCarePreviewPhoneSize.all)
                ChoiceChip(
                  label: Text(
                    '${phone.label} ${phone.size.width.toInt()}×${phone.size.height.toInt()}',
                  ),
                  selected: _previewPhoneSize.id == phone.id,
                  onSelected: (_) {
                    setState(() {
                      _previewPhoneSize = phone;
                    });
                  },
                ),
              FilterChip(
                label: const Text('單日模式'),
                selected: _previewSingleDay,
                onSelected: (bool selected) {
                  setState(() {
                    _previewSingleDay = selected;
                  });
                },
              ),
              FilterChip(
                label: const Text('單場模式'),
                selected: _previewSingleSession,
                onSelected: (bool selected) {
                  setState(() {
                    _previewSingleSession = selected;
                  });
                },
              ),
              ChoiceChip(
                label: Text(_previewPhotos ? '有照片' : '無照片'),
                selected: _previewPhotos,
                onSelected: (_) {
                  setState(() {
                    _previewPhotos = !_previewPhotos;
                  });
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: DailyCareFullJournalPreview(
            setting: preview,
            isDaycare: _previewDaycare,
            sessionLabels: const <String>[],
            sessionIndex: 0,
            showPhotos: _previewPhotos,
            usePhoneFrame: true,
            shopName: shopName,
            shopLogoUrl: shopLogo,
            phoneSize: _previewPhoneSize,
            singleDayMode: _previewSingleDay,
            singleSessionMode: _previewSingleSession,
          ),
        ),
      ],
    );
  }

  Future<void> _openMobilePreview() async {
    final DailyCareSettingModel preview = _previewSetting();
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return Scaffold(
            appBar: AppBar(title: const Text('照護日誌預覽')),
            body: DailyCareFullJournalPreview(
              setting: preview,
              isDaycare: _previewDaycare,
              sessionLabels: const <String>[],
              sessionIndex: 0,
              showPhotos: _previewPhotos,
              usePhoneFrame: false,
              shopName:
                  (_previewShopData['name'] ??
                          _previewShopData['shopName'] ??
                          '')
                      .toString(),
              shopLogoUrl: (_previewShopData['logoUrl'] ?? '').toString(),
              singleDayMode: _previewSingleDay,
              singleSessionMode: _previewSingleSession,
            ),
          );
        },
      ),
    );
  }

  Widget _logoAndTypeCard() {
    return _SettingCard(
      title: '品牌與文字',
      subtitle: '預設使用店家 LOGO。還原預設後仍是本機草稿，需確認儲存才生效。',
      child: Column(
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('顯示店家 LOGO'),
            value: _logoVisible,
            onChanged: (bool value) {
              setState(() {
                _logoVisible = value;
              });
            },
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _logoVisible = true;
                _journalTemplate = '';
                _cardRadius = 16;
                _cardPadding = 12;
                _cardGap = 12;
                _photoRadius = 10;
                _backgroundType = DailyCareJournalTheme.typeSystem;
                _pageBackgroundSource = DailyCareJournalTheme.pageSourceSystem;
                _pageBackgroundAssetId = '';
                _cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
                _cardBackgroundPreset = DailyCareJournalTheme.cardPresetNone;
                _cardDefaultSurfaceMode =
                    DailyCareJournalCardStyle.surfaceSolid;
                _cardDefaultBackgroundAssetId = '';
              });
            },
            child: const Text('還原預設（本機草稿）'),
          ),
        ],
      ),
    );
  }

  Widget _headerDisplayCard() {
    Widget switchRow(String title, bool value, ValueChanged<bool> onChanged) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        value: value,
        onChanged: (bool next) {
          setState(() => onChanged(next));
        },
      );
    }

    return _SettingCard(
      title: '頁首與顯示內容',
      subtitle: '店名固定顯示。Logo 顯示與否只由上方「顯示店家 LOGO」控制。',
      child: Column(
        children: <Widget>[
          switchRow('顯示照護照片區', _journalDisplay.showPhotoSection, (bool v) {
            _journalDisplay = _journalDisplay.copyWith(showPhotoSection: v);
          }),
        ],
      ),
    );
  }

  Widget _cardLayoutEditorCard() {
    final List<DailyCareJournalCardLayout> rows =
        DailyCareJournalCardLayout.sorted(_journalCards);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          '各卡片個別外觀',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          '點卡片展開設定。每張卡可跟隨預設，或改為單色、透明、霧化或套用圖庫。',
          style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 10),
        for (int index = 0; index < rows.length; index++)
          _cardLayoutRow(rows[index], index, rows.length),
      ],
    );
  }

  void _patchCard(DailyCareJournalCardLayout item) {
    _journalCards = Map<String, DailyCareJournalCardLayout>.from(_journalCards)
      ..[item.key] = item;
  }

  Widget _cardLayoutRow(DailyCareJournalCardLayout item, int index, int total) {
    final bool pinned = item.isPinned;
    final bool expanded = _expandedJournalCardKey == item.key;
    final String bgLabel = DailyCareJournalCardStyle.surfaceLabel(
      item.resolvedSurfaceMode == DailyCareJournalCardStyle.backgroundPreset
          ? DailyCareJournalCardStyle.surfaceLibrary
          : item.surfaceMode.trim().isEmpty
          ? DailyCareJournalCardStyle.surfaceFollow
          : item.surfaceMode,
    );
    final String widthLabel = pinned || item.isHalf ? '半寬' : '滿寬';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: () {
              setState(() {
                _expandedJournalCardKey = expanded ? null : item.key;
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${DailyCareJournalCardKeys.labelOf(item.key)}　｜　$widthLabel　｜　$bgLabel　｜　文字：${DailyCareJournalCardStyle.inkLabel(item.inkMode)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (!pinned)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('顯示此卡'),
                      value: item.visible,
                      onChanged: (bool value) {
                        setState(() {
                          _patchCard(item.copyWith(visible: value));
                        });
                      },
                    )
                  else
                    const Text(
                      '固定卡片，不可隱藏。',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  if (!pinned)
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('滿寬'),
                          selected: !item.isHalf,
                          onSelected: (_) {
                            setState(() {
                              _patchCard(
                                item.copyWith(
                                  width: DailyCareJournalCardStyle.widthFull,
                                ),
                              );
                            });
                          },
                        ),
                        ChoiceChip(
                          label: const Text('半寬'),
                          selected: item.isHalf,
                          onSelected: (_) {
                            setState(() {
                              _patchCard(
                                item.copyWith(
                                  width: DailyCareJournalCardStyle.widthHalf,
                                ),
                              );
                            });
                          },
                        ),
                      ],
                    )
                  else
                    const Text(
                      '半寬固定',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  if (!pinned)
                    Row(
                      children: <Widget>[
                        const Text('排序', style: TextStyle(fontSize: 12)),
                        IconButton(
                          tooltip: '上移',
                          onPressed: index <= 2
                              ? null
                              : () => _moveCard(item.key, -1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: '下移',
                          onPressed: index == total - 1
                              ? null
                              : () => _moveCard(item.key, 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    '背景',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final String mode
                          in DailyCareJournalCardStyle.surfaceModes)
                        ChoiceChip(
                          label: Text(
                            DailyCareJournalCardStyle.surfaceLabel(mode),
                          ),
                          selected:
                              item.surfaceMode == mode ||
                              (mode ==
                                      DailyCareJournalCardStyle.surfaceFollow &&
                                  item.surfaceMode.trim().isEmpty &&
                                  item.followsSharedBackground),
                          onSelected: (_) {
                            setState(() {
                              _patchCard(
                                item.copyWith(
                                  surfaceMode: mode,
                                  backgroundSource: DailyCareJournalCardStyle
                                      .backgroundFollow,
                                  backgroundAssetId:
                                      mode ==
                                          DailyCareJournalCardStyle
                                              .surfaceLibrary
                                      ? item.backgroundAssetId
                                      : '',
                                ),
                              );
                            });
                            if (mode ==
                                DailyCareJournalCardStyle.surfaceLibrary) {
                              _pickCardAssetFor(item);
                            }
                          },
                        ),
                    ],
                  ),
                  if (item.surfaceMode ==
                      DailyCareJournalCardStyle.surfaceLibrary)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton.icon(
                        onPressed: () => _pickCardAssetFor(item),
                        icon: const Icon(Icons.collections_outlined),
                        label: Text(
                          item.backgroundAssetId.isEmpty
                              ? '選擇圖庫圖片'
                              : '已選圖庫（${item.backgroundAssetId}）',
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    '文字顏色',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final String mode
                          in DailyCareJournalCardStyle.inkModes)
                        ChoiceChip(
                          label: Text(DailyCareJournalCardStyle.inkLabel(mode)),
                          selected: item.inkMode == mode,
                          onSelected: (_) {
                            setState(() {
                              _patchCard(item.copyWith(inkMode: mode));
                            });
                          },
                        ),
                    ],
                  ),
                  if (item.inkMode == DailyCareJournalCardStyle.inkCustom)
                    _cardInkColorRow(item),
                  const SizedBox(height: 8),
                  const Text(
                    '標題小圖示',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _cardTitleIconEditor(item),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardInkColorRow(DailyCareJournalCardLayout item) {
    final int argb = item.inkColorArgb == 0
        ? DailyCareInk.dark.toARGB32()
        : item.inkColorArgb;
    const List<int> swatches = <int>[
      0xFF3A332C,
      0xFF2F5D50,
      0xFF3D6F9F,
      0xFFC47A4A,
      0xFFF6F0E6,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          for (final int color in swatches)
            InkWell(
              onTap: () {
                setState(() {
                  _patchCard(item.copyWith(inkColorArgb: color));
                });
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Color(color),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: argb == color ? Colors.black87 : Colors.black26,
                    width: argb == color ? 2 : 1,
                  ),
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              final int? next = await showStoreBannerColorPicker(
                context,
                initial: Color(argb),
              );
              if (next == null || !mounted) {
                return;
              }
              setState(() {
                _patchCard(item.copyWith(inkColorArgb: next));
              });
            },
            icon: const Icon(Icons.palette_outlined, size: 18),
            label: const Text('色盤'),
          ),
          SizedBox(
            width: 108,
            child: TextFormField(
              key: ValueKey<int>(argb),
              initialValue:
                  '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
              decoration: const InputDecoration(
                isDense: true,
                labelText: '#RRGGBB',
                border: OutlineInputBorder(),
              ),
              onFieldSubmitted: (String raw) {
                final int? parsed = _parseRgbHex(raw);
                if (parsed == null) {
                  return;
                }
                setState(() {
                  _patchCard(item.copyWith(inkColorArgb: parsed));
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  int? _parseRgbHex(String raw) {
    final String hex = raw.trim().replaceFirst('#', '');
    if (hex.length != 6) {
      return null;
    }
    final int? rgb = int.tryParse(hex, radix: 16);
    if (rgb == null) {
      return null;
    }
    return 0xFF000000 | rgb;
  }

  void _moveCard(String key, int delta) {
    final List<DailyCareJournalCardLayout> rows =
        DailyCareJournalCardLayout.sorted(_journalCards);
    final int index = rows.indexWhere(
      (DailyCareJournalCardLayout row) => row.key == key,
    );
    final int next = index + delta;
    if (index < 0 || next < 0 || next >= rows.length) {
      return;
    }
    final DailyCareJournalCardLayout a = rows[index];
    final DailyCareJournalCardLayout b = rows[next];
    if (a.isPinned || b.isPinned) {
      return;
    }
    setState(() {
      final Map<String, DailyCareJournalCardLayout> nextMap =
          Map<String, DailyCareJournalCardLayout>.from(_journalCards);
      nextMap[a.key] = a.copyWith(order: b.order);
      nextMap[b.key] = b.copyWith(order: a.order);
      _journalCards = nextMap;
    });
  }

  Widget _modeSelector({
    required String value,
    required ValueChanged<String> onChanged,
    required bool daycare,
    required bool allowByOffer,
  }) {
    final List<_ReportModeOption> options = <_ReportModeOption>[
      const _ReportModeOption(
        value: DailyCareReportMode.includedFixed,
        title: '固定提供',
        subtitle: '所有訂單提供相同場次數量與名稱',
      ),
      if (allowByOffer)
        _ReportModeOption(
          value: DailyCareReportMode.includedByOffer,
          title: '依房型提供',
          subtitle: daycare
              ? '依安親房型設定場次，購買時即確定，不等分房。'
              : '各房型只設定回報幾場與各場名稱，購買房型時即確定。',
        ),
      const _ReportModeOption(
        value: DailyCareReportMode.paidAddon,
        title: '付費加購',
        subtitle: '店家不免費提供；顧客購買後才享有回報及可附照片的服務。',
      ),
    ];
    final String selectorValue =
        options.any((_ReportModeOption option) => option.value == value)
        ? value
        : '';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth >= 440;
        if (!compact) {
          return RadioGroup<String>(
            groupValue: selectorValue,
            onChanged: (String? next) {
              if (next != null) {
                onChanged(next);
              }
            },
            child: Column(
              children: <Widget>[
                for (final _ReportModeOption option in options)
                  RadioListTile<String>(
                    value: option.value,
                    title: Text(option.title),
                    subtitle: Text(option.subtitle),
                  ),
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int index = 0; index < options.length; index++) ...<Widget>[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: _ReportModeCard(
                  option: options[index],
                  selected: selectorValue == options[index].value,
                  onTap: () => onChanged(options[index].value),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStayRuleCard() {
    return _SettingCard(
      title: '住宿回報規則',
      subtitle: _shopDaycareOn
          ? '住宿獨立保存啟用狀態、模式、場次與付費方案。開啟後，入住中的房間才會出現住宿照護紀錄填寫入口。此開關不控制安親。'
          : '住宿獨立保存啟用狀態、模式、場次與付費方案。開啟後，入住中的房間才會出現住宿照護紀錄填寫入口。',
      trailing: _EnableSwitch(
        label: '啟用',
        value: _enabled,
        switchKey: const Key('stay-report-enabled'),
        onChanged: (bool value) {
          setState(() {
            _enabled = value;
          });
        },
      ),
      dimmed: !_enabled,
      child: Column(
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '回報日期依住宿晚數計算：入住日包含，退房日不包含。',
              style: TextStyle(height: 1.4),
            ),
          ),
          const SizedBox(height: 8),
          _modeSelector(
            value: _stayReportMode,
            onChanged: (String value) {
              setState(() {
                _stayReportMode = value;
              });
            },
            daycare: false,
            allowByOffer: true,
          ),
          if (_stayReportMode == DailyCareReportMode.includedFixed) ...<Widget>[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _sessionCount,
              decoration: const InputDecoration(labelText: '每天回報幾場'),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 1, child: Text('1 場')),
                DropdownMenuItem<int>(value: 2, child: Text('2 場')),
                DropdownMenuItem<int>(value: 3, child: Text('3 場')),
              ],
              onChanged: (int? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _sessionCount = value;
                  _syncSessionLabelControllers(_sessionCount);
                });
              },
            ),
            ..._sessionNameFields(_sessionCount, _sessionLabelControllers),
          ],
          if (_stayReportMode == DailyCareReportMode.includedByOffer)
            _roomTypeQuotaEditor(),
          if (_stayReportMode == DailyCareReportMode.paidAddon)
            _paidPlanEditor(daycare: false),
        ],
      ),
    );
  }

  List<Widget> _sessionNameFields(
    int count,
    List<TextEditingController> controllers,
  ) {
    final int safeCount = count < 0
        ? 0
        : (count > controllers.length ? controllers.length : count);
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = 8;
            const double minFieldWidth = 160;
            final bool sideBySide =
                safeCount > 1 &&
                constraints.maxWidth >=
                    safeCount * minFieldWidth + (safeCount - 1) * gap;
            final List<Widget> fields = List<Widget>.generate(safeCount, (
              int index,
            ) {
              return TextField(
                controller: controllers[index],
                decoration: InputDecoration(labelText: '第 ${index + 1} 場名稱'),
                onChanged: (_) => setState(() {}),
              );
            });
            if (!sideBySide) {
              return Column(
                children: <Widget>[
                  for (
                    int index = 0;
                    index < fields.length;
                    index++
                  ) ...<Widget>[
                    if (index > 0) const SizedBox(height: 8),
                    fields[index],
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int index = 0; index < fields.length; index++) ...<Widget>[
                  if (index > 0) const SizedBox(width: gap),
                  Expanded(child: fields[index]),
                ],
              ],
            );
          },
        ),
      ),
    ];
  }

  Widget _paidPlanEditor({required bool daycare}) {
    final DailyCarePaidPlan plan = _clampedPaidPlan(
      daycare ? _daycarePaidPlan : _stayPaidPlan,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: TextEditingController(text: plan.name)
            ..selection = TextSelection.collapsed(offset: plan.name.length),
          decoration: const InputDecoration(labelText: '方案名稱'),
          onChanged: (String value) {
            setState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(name: value);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(name: value);
              }
            });
          },
        ),
        TextField(
          controller: TextEditingController(text: plan.description)
            ..selection = TextSelection.collapsed(
              offset: plan.description.length,
            ),
          decoration: const InputDecoration(labelText: '方案說明'),
          maxLines: 2,
          onChanged: (String value) {
            setState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(
                  description: value,
                );
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(description: value);
              }
            });
          },
        ),
        if (!daycare)
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: DailyCareReportMode.normalizeChargeUnit(
              plan.chargeUnit,
            ),
            decoration: const InputDecoration(labelText: '收費方式'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: DailyCareReportMode.chargePerServiceDay,
                child: Text('每日計費（依服務日期）'),
              ),
              DropdownMenuItem<String>(
                value: DailyCareReportMode.chargeOncePerStay,
                child: Text('整筆住宿收費一次'),
              ),
            ],
            onChanged: (String? value) {
              if (value == null) {
                return;
              }
              setState(() {
                _stayPaidPlan = _stayPaidPlan.copyWith(chargeUnit: value);
              });
            },
          ),
        TextField(
          keyboardType: TextInputType.number,
          controller: TextEditingController(text: '${plan.price}')
            ..selection = TextSelection.collapsed(
              offset: '${plan.price}'.length,
            ),
          decoration: InputDecoration(labelText: daycare ? '每筆價格' : '價格'),
          onChanged: (String value) {
            final int price = int.tryParse(value) ?? 0;
            setState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(price: price);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(price: price);
              }
            });
          },
        ),
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: plan.reports,
          decoration: InputDecoration(labelText: daycare ? '每筆回報幾場' : '每日回報幾場'),
          items: const <DropdownMenuItem<int>>[
            DropdownMenuItem<int>(value: 1, child: Text('1 場')),
            DropdownMenuItem<int>(value: 2, child: Text('2 場')),
            DropdownMenuItem<int>(value: 3, child: Text('3 場')),
          ],
          onChanged: (int? value) {
            if (value == null) {
              return;
            }
            setState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(reports: value);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(reports: value);
              }
            });
          },
        ),
        ..._sessionNameFields(
          plan.reports,
          daycare ? _daycareLabelControllers : _sessionLabelControllers,
        ),
      ],
    );
  }

  Widget _roomTypeQuotaEditor({bool daycare = false}) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ShopRoomService.instance.getRoomTypes(widget.shopId),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<Map<String, dynamic>>> snap,
          ) {
            final List<Map<String, dynamic>> types =
                snap.data ?? const <Map<String, dynamic>>[];
            if (types.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('尚未設定房型'),
              );
            }
            return Column(
              children: types.map((Map<String, dynamic> type) {
                final String id = (type['id'] ?? type['roomTypeId'] ?? '')
                    .toString();
                final String name = (type['name'] ?? id).toString();
                final DailyCareOfferQuota? quota = daycare
                    ? _daycareOfferQuotas[id]
                    : _stayOfferQuotas[id];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name),
                  subtitle: Text(
                    quota == null || !quota.configured
                        ? '尚未設定場次，下單時無法使用此房型照護回報'
                        : '每天 ${quota.reports} 場：${quota.resolvedLabels().join('、')}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      int reports = quota?.reports ?? 1;
                      final List<TextEditingController> names =
                          List<TextEditingController>.generate(
                            3,
                            (int index) => TextEditingController(
                              text:
                                  quota != null &&
                                      index < quota.sessionLabels.length
                                  ? quota.sessionLabels[index]
                                  : '',
                            ),
                          );
                      final bool? ok = await showDialog<bool>(
                        context: context,
                        builder: (BuildContext context) {
                          return AlertDialog(
                            title: Text('$name 場次'),
                            content: StatefulBuilder(
                              builder:
                                  (BuildContext context, StateSetter setLocal) {
                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        DropdownButtonFormField<int>(
                                          isExpanded: true,
                                          initialValue: reports,
                                          decoration: const InputDecoration(
                                            labelText: '每天回報幾場',
                                          ),
                                          items: const <DropdownMenuItem<int>>[
                                            DropdownMenuItem<int>(
                                              value: 1,
                                              child: Text('1 場'),
                                            ),
                                            DropdownMenuItem<int>(
                                              value: 2,
                                              child: Text('2 場'),
                                            ),
                                            DropdownMenuItem<int>(
                                              value: 3,
                                              child: Text('3 場'),
                                            ),
                                          ],
                                          onChanged: (int? value) {
                                            setLocal(() {
                                              reports = value ?? 1;
                                            });
                                          },
                                        ),
                                        for (int i = 0; i < reports; i++)
                                          TextField(
                                            controller: names[i],
                                            decoration: InputDecoration(
                                              labelText: '第 ${i + 1} 場名稱',
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                            ),
                            actions: <Widget>[
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('套用草稿'),
                              ),
                            ],
                          );
                        },
                      );
                      if (ok == true) {
                        setState(() {
                          final DailyCareOfferQuota next = DailyCareOfferQuota(
                            configured: true,
                            reports: reports,
                            sessionLabels: List<String>.generate(
                              reports,
                              (int i) => names[i].text.trim(),
                            ),
                          );
                          if (daycare) {
                            _daycareOfferQuotas[id] = next;
                          } else {
                            _stayOfferQuotas[id] = next;
                          }
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            );
          },
    );
  }

  Widget _buildDaycareRuleCard() {
    return _SettingCard(
      title: '安親回報規則',
      subtitle: '顯示為每筆安親回報次數。全店安親關閉時會隱藏此區，不會清除資料。',
      trailing: _EnableSwitch(
        label: '啟用',
        value: _daycareEnabled,
        switchKey: const Key('daycare-report-enabled'),
        onChanged: (bool value) {
          setState(() {
            _daycareEnabled = value;
          });
        },
      ),
      dimmed: !_daycareEnabled,
      child: Column(
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('每筆安親服務於服務當日提供回報。', style: TextStyle(height: 1.4)),
          ),
          const SizedBox(height: 8),
          if (_daycareModeIncompatible)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                DailyCareSettingService.incompatibleDaycareReportMessage,
                style: TextStyle(color: Color(0xFFB42318), height: 1.4),
              ),
            ),
          _modeSelector(
            value: _daycareReportMode,
            onChanged: (String value) {
              setState(() {
                _daycareReportMode = value;
              });
            },
            daycare: true,
            allowByOffer: _daycareRoomBased,
          ),
          if (_daycareReportMode ==
              DailyCareReportMode.includedFixed) ...<Widget>[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _daycareSessionCount,
              decoration: const InputDecoration(labelText: '每筆回報幾場'),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 1, child: Text('1 場')),
                DropdownMenuItem<int>(value: 2, child: Text('2 場')),
                DropdownMenuItem<int>(value: 3, child: Text('3 場')),
              ],
              onChanged: (int? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _daycareSessionCount = value;
                  _syncDaycareLabelControllers(_daycareSessionCount);
                });
              },
            ),
            ..._sessionNameFields(
              _daycareSessionCount,
              _daycareLabelControllers,
            ),
          ],
          if (_daycareRoomBased &&
              _daycareReportMode == DailyCareReportMode.includedByOffer)
            _roomTypeQuotaEditor(daycare: true),
          if (_daycareReportMode == DailyCareReportMode.paidAddon)
            _paidPlanEditor(daycare: true),
        ],
      ),
    );
  }

  Widget _buildSessionCard() {
    return _SettingCard(
      title: '每天填寫次數',
      subtitle: '每個房間每天填寫一份或多份紀錄。紀錄仍以順序辨識，改名稱不會影響舊紀錄。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 1, label: Text('1 次')),
              ButtonSegment<int>(value: 2, label: Text('2 次')),
              ButtonSegment<int>(value: 3, label: Text('3 次')),
            ],
            selected: <int>{_sessionCount},
            onSelectionChanged: (Set<int> values) {
              if (values.isEmpty) return;

              setState(() {
                _sessionCount = values.first;
                _syncSessionLabelControllers(_sessionCount);
              });
            },
          ),
          const SizedBox(height: 16),
          Text(
            _shopDaycareOn ? '照護紀錄名稱（第 1～3 個名稱同時給安親回報使用）' : '照護紀錄名稱',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (int index = 0; index < 3; index++) ...<Widget>[
            TextField(
              controller: _sessionLabelControllers[index],
              maxLength: DailyCareJournalTheme.sessionLabelMaxLength,
              decoration: InputDecoration(
                labelText: '照護 ${index + 1}',
                hintText: DailyCareSettingModel.fallbackSessionLabel(index),
                border: const OutlineInputBorder(),
                counterText: '',
              ),
            ),
            if (index < 2) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildAppearanceCard({bool pageOnly = false}) {
    final bool legacyPageImage =
        _pageBackgroundSource != DailyCareJournalTheme.pageSourceLibrary &&
        _backgroundType == DailyCareJournalTheme.typeImage &&
        _backgroundImageUrl.trim().isNotEmpty;
    final bool showPageImageOptions =
        _pageBackgroundSource == DailyCareJournalTheme.pageSourceLibrary ||
        legacyPageImage;
    final bool showCardImageOptions =
        _cardDefaultSurfaceMode == DailyCareJournalCardStyle.surfaceLibrary;

    return _SettingCard(
      title: pageOnly ? '整頁背景' : '卡片預設與個別外觀',
      subtitle: '整頁、卡片預設與單卡外觀分開設定。背景圖只能從平台圖庫套用。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (pageOnly) ...<Widget>[
            const Text(
              '整頁背景',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              '選項：系統預設、內建單色、套用圖庫。',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                      DailyCareJournalTheme.pageSourceSystem,
                  label: '系統預設',
                  color: const Color(0xFFF5F6F8),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceSystem;
                      _backgroundType = DailyCareJournalTheme.typeSystem;
                      _pageBackgroundAssetId = '';
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorWarm,
                  label: '暖米色',
                  color: const Color(0xFFF6EFE4),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorWarm;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorBlue,
                  label: '淡藍色',
                  color: const Color(0xFFE8F1F8),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorBlue;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorPink,
                  label: '淡粉色',
                  color: const Color(0xFFF8E9EE),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorPink;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                          DailyCareJournalTheme.pageSourceColor &&
                      _backgroundColorKey == DailyCareJournalTheme.colorGreen,
                  label: '淡綠色',
                  color: const Color(0xFFE8F3EA),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceColor;
                      _backgroundType = DailyCareJournalTheme.typeColor;
                      _backgroundColorKey = DailyCareJournalTheme.colorGreen;
                    });
                  },
                ),
                _appearanceChoice(
                  selected:
                      _pageBackgroundSource ==
                      DailyCareJournalTheme.pageSourceLibrary,
                  label: '套用圖庫',
                  color: const Color(0xFFEDE7F6),
                  onTap: () {
                    setState(() {
                      _pageBackgroundSource =
                          DailyCareJournalTheme.pageSourceLibrary;
                      _backgroundType = DailyCareJournalTheme.typeSystem;
                    });
                    _pickPageAsset();
                  },
                ),
              ],
            ),
            if (legacyPageImage)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  '目前仍使用舊版店家背景圖。選擇上方選項後，會改用系統預設、單色或平台圖庫。',
                  style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                ),
              ),
            if (showPageImageOptions) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickPageAsset,
                icon: const Icon(Icons.collections_outlined),
                label: Text(
                  _pageBackgroundAssetId.isEmpty ? '選擇圖庫圖片' : '重新選擇圖庫圖片',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '圖片顯示方式',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _backgroundImageFit,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() {
                    _backgroundImageFit = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitCover,
                      title: Text('填滿畫面'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitContain,
                      title: Text('完整顯示'),
                    ),
                  ],
                ),
              ),
              const Text(
                '背景淡化程度',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _backgroundImageFade,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() {
                    _backgroundImageFade = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeNone,
                      title: Text('原圖'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeLight,
                      title: Text('淡化'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeHeavy,
                      title: Text('很淡'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
          if (!pageOnly) ...<Widget>[
            const Text(
              '卡片預設外觀',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              '所有照護內容卡的預設背景。單色使用現有色卡。',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String mode in <String>[
                  DailyCareJournalCardStyle.surfaceSolid,
                  DailyCareJournalCardStyle.surfaceTransparent,
                  DailyCareJournalCardStyle.surfaceFrosted,
                  DailyCareJournalCardStyle.surfaceLibrary,
                ])
                  ChoiceChip(
                    label: Text(DailyCareJournalCardStyle.surfaceLabel(mode)),
                    selected: _cardDefaultSurfaceMode == mode,
                    onSelected: (_) {
                      setState(() {
                        _cardDefaultSurfaceMode = mode;
                        if (mode != DailyCareJournalCardStyle.surfaceLibrary) {
                          _cardBackgroundType =
                              DailyCareJournalTheme.cardTypeSolid;
                        }
                      });
                      if (mode == DailyCareJournalCardStyle.surfaceLibrary) {
                        _pickDefaultCardAsset();
                      }
                    },
                  ),
              ],
            ),
            if (showCardImageOptions) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickDefaultCardAsset,
                icon: const Icon(Icons.collections_outlined),
                label: Text(
                  _cardDefaultBackgroundAssetId.isEmpty
                      ? '選擇卡片圖庫圖片'
                      : '重新選擇卡片圖庫圖片',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '卡片圖片顯示方式',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _cardBackgroundImageFit,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() {
                    _cardBackgroundImageFit = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitCover,
                      title: Text('填滿卡片'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fitContain,
                      title: Text('完整顯示'),
                    ),
                  ],
                ),
              ),
              const Text(
                '卡片圖片淡化程度',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              RadioGroup<String>(
                groupValue: _cardBackgroundImageFade,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() {
                    _cardBackgroundImageFade = value;
                  });
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeNone,
                      title: Text('原圖'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeLight,
                      title: Text('淡化'),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: DailyCareJournalTheme.fadeHeavy,
                      title: Text('很淡'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            _cardLayoutEditorCard(),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _headerAppearanceCard(DailyCareSettingModel preview) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7D7C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '頁首卡片外觀',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '套用到日期選擇、場次選擇與房間基本資訊。與照護內容分類卡分開設定。',
            style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text('文字顏色', style: TextStyle(fontWeight: FontWeight.w700)),
          RadioGroup<String>(
            groupValue: _journalHeader.inkMode,
            onChanged: (String? value) {
              if (value == null) return;
              setState(() {
                _journalHeader = _journalHeader.copyWith(inkMode: value);
              });
            },
            child: const Column(
              children: <Widget>[
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkAuto,
                  title: Text('自動'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkDark,
                  title: Text('深色'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkLight,
                  title: Text('淺色'),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: DailyCareJournalCardStyle.inkCustom,
                  title: Text('自訂顏色'),
                ),
              ],
            ),
          ),
          if (_journalHeader.inkMode == DailyCareJournalCardStyle.inkCustom)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final int color in const <int>[
                    0xFF3A332C,
                    0xFF2F5D50,
                    0xFF3D6F9F,
                    0xFFC47A4A,
                    0xFFF6F0E6,
                  ])
                    InkWell(
                      onTap: () {
                        setState(() {
                          _journalHeader = _journalHeader.copyWith(
                            inkColorArgb: color,
                          );
                        });
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(color),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _journalHeader.inkColorArgb == color
                                ? Colors.black87
                                : Colors.black26,
                            width: _journalHeader.inkColorArgb == color ? 2 : 1,
                          ),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final int argb = _journalHeader.inkColorArgb == 0
                          ? DailyCareInk.dark.toARGB32()
                          : _journalHeader.inkColorArgb;
                      final int? next = await showStoreBannerColorPicker(
                        context,
                        initial: Color(argb),
                      );
                      if (next == null || !mounted) {
                        return;
                      }
                      setState(() {
                        _journalHeader = _journalHeader.copyWith(
                          inkColorArgb: next,
                        );
                      });
                    },
                    icon: const Icon(Icons.palette_outlined, size: 18),
                    label: const Text('色盤'),
                  ),
                ],
              ),
            ),
          const Text('卡片顯示', style: TextStyle(fontWeight: FontWeight.w700)),
          RadioGroup<bool>(
            groupValue: _journalHeader.useCardBackground,
            onChanged: (bool? value) {
              if (value == null) return;
              setState(() {
                _journalHeader = _journalHeader.copyWith(
                  useCardBackground: value,
                );
              });
            },
            child: const Column(
              children: <Widget>[
                RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text('純色卡片'),
                ),
                RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text('使用目前選擇的卡片背景圖片'),
                ),
              ],
            ),
          ),
          Text(
            preview.journalHeader.useCardBackground
                ? '頁首卡會套用目前內容卡片的圖片、填滿／完整顯示與淡化程度。'
                : '頁首卡維持原本淺奶油底與深色文字，舊店家外觀不變。',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _appearanceChoice({
    required bool selected,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 88,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF3D6F9F) : Colors.black12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Container(
              height: 36,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldCategory({
    required String title,
    required String category,
    required IconData icon,
    required List<_CareFieldOption> builtInFields,
    bool allowCustom = true,
  }) {
    final List<DailyCareCustomField> customFields = _customFields
        .where((DailyCareCustomField field) => field.category == category)
        .toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: const Color(0xFF3D6F9F)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (allowCustom)
                TextButton.icon(
                  onPressed: () {
                    _showAddCustomFieldDialog(category);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('新增'),
                ),
            ],
          ),

          for (final _CareFieldOption option in builtInFields)
            option.fixed
                ? ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: DailyCareFieldIcon(
                      fieldKey: option.key,
                      setting: _draftSetting(),
                    ),
                    title: Text(option.label),
                    subtitle: _formatHint(option.inputType),
                  )
                : CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    secondary: DailyCareFieldIcon(
                      fieldKey: option.key,
                      setting: _draftSetting(),
                    ),
                    title: Text(option.label),
                    subtitle: _formatHint(option.inputType),
                    value: _enabledFields.contains(option.key),
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _enabledFields.add(option.key);
                        } else {
                          _enabledFields.remove(option.key);
                        }
                      });
                    },
                  ),

          if (allowCustom)
            for (final DailyCareCustomField field in customFields)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconButton(
                  key: ValueKey('custom-field-icon-${field.id}'),
                  tooltip: '設定圖示',
                  onPressed: () => _pickCustomFieldIcon(field),
                  icon: DailyCareFieldIcon(
                    fieldKey: field.id,
                    setting: _draftSetting(),
                    size: 26,
                  ),
                ),
                title: Text(field.label),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _formatHint(field.inputType),
                    TextButton(
                      onPressed: () => _pickCustomFieldIcon(field),
                      child: Text(
                        field.iconKey.isEmpty && field.iconUrl.isEmpty
                            ? '設定圖示'
                            : '更換圖示',
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: '刪除自訂項目',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      _customFields.removeWhere(
                        (DailyCareCustomField item) => item.id == field.id,
                      );
                    });
                  },
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildFieldsCard() {
    final categories = <(String, Widget)>[
      (
        'environment',
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F7FC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('環境狀況', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.thermostat_outlined),
                title: Text('室內溫度'),
              ),
              _formatHint(DailyCareReportFormat.temperature),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.water_drop_outlined),
                title: Text('室內濕度'),
              ),
              _formatHint(DailyCareReportFormat.humidity),
              const SizedBox(height: 8),
              const Text(
                '溫度與濕度固定存在於環境狀況，不可關閉。',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
      (
        'toilet',
        _buildFieldCategory(
          title: '大小便狀況',
          category: 'toilet',
          icon: Icons.health_and_safety_outlined,
          allowCustom: false,
          builtInFields: _fieldOptions
              .where(
                (_CareFieldOption item) =>
                    <String>['stool', 'urine'].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'food',
        _buildFieldCategory(
          title: '飲食與飲水',
          category: 'food',
          icon: Icons.restaurant_outlined,
          allowCustom: false,
          builtInFields: _fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'water',
                  'dryFood',
                  'wetFood',
                  'snack',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'activity',
        _buildFieldCategory(
          title: '活動與玩樂',
          category: 'activity',
          icon: Icons.sports_esports_outlined,
          builtInFields: _fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'wandToy',
                  'scratchBoard',
                  'jumpPlatform',
                  'toyBall',
                  'catHouse',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'relax',
        _buildFieldCategory(
          title: '放鬆與用品',
          category: 'relax',
          icon: Icons.eco_outlined,
          builtInFields: _fieldOptions
              .where(
                (_CareFieldOption item) => <String>[
                  'catnip',
                  'silverVine',
                  'catGrass',
                ].contains(item.key),
              )
              .toList(),
        ),
      ),
      (
        'other',
        _buildFieldCategory(
          title: '文字紀錄',
          category: 'other',
          icon: Icons.notes_outlined,
          builtInFields: _fieldOptions
              .where((_CareFieldOption item) => item.key == 'generalNote')
              .toList(),
        ),
      ),
    ];
    final visible = categories
        .where(
          (item) => _contentCategory == 'all' || item.$1 == _contentCategory,
        )
        .toList();
    return _SettingCard(
      title: '照護紀錄欄位',
      subtitle: '環境狀況的溫度與濕度、大小便狀況的大便與尿尿為固定紀錄，不可關閉。',
      child: LayoutBuilder(
        builder: (context, c) {
          final columns = _contentCategory == 'all' && c.maxWidth >= 620
              ? 2
              : 1;
          final width = (c.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 0,
            children: [
              for (final item in visible)
                SizedBox(width: width, child: item.$2),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDaycareCareCard() {
    return _SettingCard(
      title: '安親照護回報',
      subtitle: '開啟後，可在今日安親看板與安親訂單詳細填寫本次安親回報。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用安親照護回報'),
            subtitle: const Text('開啟後，可在今日安親看板與安親訂單詳細填寫本次安親回報。'),
            value: _daycareEnabled,
            onChanged: (bool value) {
              setState(() {
                _daycareEnabled = value;
              });
            },
          ),
          if (_daycareEnabled) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              '每筆安親回報次數',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(value: 1, label: Text('1 次')),
                ButtonSegment<int>(value: 2, label: Text('2 次')),
                ButtonSegment<int>(value: 3, label: Text('3 次')),
              ],
              selected: <int>{_daycareSessionCount},
              onSelectionChanged: (Set<int> values) {
                if (values.isEmpty) {
                  return;
                }
                setState(() {
                  _daycareSessionCount = values.first;
                });
              },
            ),
            const SizedBox(height: 8),
            Text(
              '回報名稱使用上方「照護紀錄名稱」的第 1～$_daycareSessionCount 個。',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotoCard() {
    return _SettingCard(
      title: '照護照片',
      subtitle: '照片會使用壓縮預覽圖顯示，下載版會控制尺寸以降低儲存與流量成本。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('啟用照護照片'),
            value: _photoEnabled,
            onChanged: (bool value) {
              setState(() {
                _photoEnabled = value;
              });
            },
          ),
          const Divider(),
          const Text(
            '每房每天最多 6 張（不乘寵物數、不乘場次）。同房寵物共用額度。',
            style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadCard() {
    return _SettingCard(
      title: '實際結束後下載期限',
      subtitle: _shopDaycareOn
          ? '住宿以實際退房、安親以實際結束起算 24 小時。不從上傳或預定時間起算，補退款也不延長。檔案由後續排程清除，不保證第 24 小時整點已全部刪除。'
          : '住宿以實際退房起算 24 小時。不從上傳或預定時間起算，補退款也不延長。檔案由後續排程清除，不保證第 24 小時整點已全部刪除。',
      child: const Text('固定保留 24 小時，此期限由平台統一，確認儲存時仍會一併寫入設定。'),
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.dimmed = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: 5),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 14),
          ],
          Opacity(opacity: dimmed ? 0.48 : 1, child: child),
        ],
      ),
    );
  }
}

class _EnableSwitch extends StatelessWidget {
  const _EnableSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.switchKey,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key switchKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        Switch(key: switchKey, value: value, onChanged: onChanged),
      ],
    );
  }
}

class _ReportModeOption {
  const _ReportModeOption({
    required this.value,
    required this.title,
    required this.subtitle,
  });

  final String value;
  final String title;
  final String subtitle;
}

class _ReportModeCard extends StatelessWidget {
  const _ReportModeCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ReportModeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const Color brand = Color(0xFF3D6F9F);
    return Material(
      color: selected ? const Color(0xFFE7F0F8) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? brand : const Color(0xFFE5E7EB),
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                option.title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? brand : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                option.subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CareFieldOption {
  const _CareFieldOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.inputType,
    this.fixed = false,
  });

  final String key;
  final String label;
  final IconData icon;
  final String inputType;
  final bool fixed;
}
