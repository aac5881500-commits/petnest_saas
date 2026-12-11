part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageData on _DailyCareSettingPageState {
  Future<void> _loadDaycarePricing() async {
    try {
      final DaycareSettingsModel settings = await DaycareSettingsService
          .instance
          .get(widget.shopId);
      if (!mounted) {
        return;
      }
      _updateSplitState(() {
        _daycareRoomBased = settings.isRoomBased;
        _daycarePricingReady = true;
      });
    } catch (error) {
      debugPrint('讀取安親收費方式失敗：$error');
      if (!mounted) {
        return;
      }
      _updateSplitState(() {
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

      _updateSplitState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('讀取設定失敗：$e')));
    }
  }

  void _applyLoaded(DailyCareSettingModel setting) {
    if (!mounted) return;

    _updateSplitState(() {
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
}
