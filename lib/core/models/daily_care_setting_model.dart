// 檔案名稱：lib/core/models/daily_care_setting_model.dart
// 功能說明：保存店家每日照護紀錄的啟用狀態、填寫次數
// 🐾 每日照護紀錄設定 Model
// 顯示欄位、自訂欄位、照片功能、日誌外觀與退房後下載期限。

import 'package:flutter/material.dart';

import 'daily_care_journal_layout.dart';
import 'daily_care_offer_quota.dart';
import 'daily_care_paid_plan.dart';
import 'daily_care_report_mode.dart';

/// 🧩 店家自訂照護欄位
///
/// 店家可以依自己的照護流程新增欄位，
/// 例如：吃藥、梳毛、精神狀況、清耳朵等。
class DailyCareCustomField {
  const DailyCareCustomField({
    required this.id,
    required this.label,
    required this.category,
    required this.inputType,
    this.iconKey = '',
    this.iconUrl = '',
    this.iconStoragePath = '',
  });

  /// 自訂欄位固定 ID
  ///
  /// 例如：
  /// custom_1720000000000
  final String id;

  /// 顯示名稱
  ///
  /// 例如：
  /// 吃藥
  /// 梳毛
  /// 精神狀況
  final String label;

  /// 欄位分類
  ///
  /// food     = 飲食與飲水
  /// toilet   = 大小便狀況
  /// activity = 活動與玩樂
  /// relax    = 放鬆與用品
  /// other    = 其他紀錄
  final String category;

  /// 填寫方式
  ///
  /// yesNo     = 有／無
  /// amount    = 無／少／一般／多
  /// condition = 正常／偏少／偏多／異常
  /// text      = 自由文字
  final String inputType;
  final String iconKey, iconUrl, iconStoragePath;

  /// 從 Firestore Map 建立自訂欄位
  factory DailyCareCustomField.fromMap(Map<String, dynamic> map) {
    return DailyCareCustomField(
      id: map['id']?.toString().trim() ?? '',
      label: map['label']?.toString().trim() ?? '',
      category: map['category']?.toString().trim() ?? 'other',
      inputType: map['inputType']?.toString().trim() ?? 'yesNo',
      iconKey: map['iconKey']?.toString() ?? '',
      iconUrl: map['iconUrl']?.toString() ?? '',
      iconStoragePath: map['iconStoragePath']?.toString() ?? '',
    );
  }

  /// 轉成 Firestore Map
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'category': category,
      'inputType': inputType,
      if (iconKey.isNotEmpty) 'iconKey': iconKey,
      if (iconUrl.isNotEmpty) 'iconUrl': iconUrl,
      if (iconStoragePath.isNotEmpty) 'iconStoragePath': iconStoragePath,
    };
  }

  /// 複製並修改部分內容
  DailyCareCustomField copyWith({
    String? id,
    String? label,
    String? category,
    String? inputType,
    String? iconKey,
    String? iconUrl,
    String? iconStoragePath,
  }) {
    return DailyCareCustomField(
      id: id ?? this.id,
      label: label ?? this.label,
      category: category ?? this.category,
      inputType: inputType ?? this.inputType,
      iconKey: iconKey ?? this.iconKey,
      iconUrl: iconUrl ?? this.iconUrl,
      iconStoragePath: iconStoragePath ?? this.iconStoragePath,
    );
  }
}

/// 回報格式標籤：沿用既有 inputType，不另建資料結構。
class DailyCareReportFormat {
  DailyCareReportFormat._();

  static const String yesNo = 'yesNo';
  static const String amount = 'amount';
  static const String condition = 'condition';
  static const String text = 'text';
  static const String temperature = 'temperature';
  static const String humidity = 'humidity';

  static const List<String> alwaysOnFields = <String>['stool', 'urine'];

  static String builtInInputType(String key) {
    switch (key) {
      case 'temperature':
        return temperature;
      case 'humidity':
        return humidity;
      case 'water':
      case 'dryFood':
      case 'wetFood':
      case 'snack':
      case 'stool':
      case 'urine':
        return condition;
      case 'generalNote':
      case 'petNotes':
        return text;
      default:
        return yesNo;
    }
  }

  static bool isAlwaysOn(String key) => alwaysOnFields.contains(key);

  static List<String> persistableEnabledFields(Iterable<String> fields) {
    return fields
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty && !isAlwaysOn(value))
        .toList();
  }

  static String optionsLabel(String inputType) {
    switch (inputType) {
      case amount:
        return '無／少／一般／多';
      case condition:
        return '正常／偏少／偏多／異常';
      case text:
        return '自由文字';
      case temperature:
        return '數值 °C';
      case humidity:
        return '數值 %';
      case yesNo:
        return '有／無';
      default:
        return inputType.trim().isEmpty ? '有／無' : inputType.trim();
    }
  }

  static String hintOf(String inputType) => '回報格式：${optionsLabel(inputType)}';
}

/// 🎨 每日照護日誌外觀
///
/// backgroundType：
/// system = 系統預設底色
/// color  = 內建色卡
/// image  = 店家自訂背景圖片
///
/// 未來可再擴充官方主題／節慶圖，不必改舊欄位語意。
class DailyCareJournalTheme {
  static const String typeSystem = 'system';
  static const String typeColor = 'color';
  static const String typeImage = 'image';
  static const String pageSourceSystem = 'system';
  static const String pageSourceColor = 'color';
  static const String pageSourceLibrary = 'library';

  static const String colorDefault = 'default';
  static const String colorWarm = 'warm';
  static const String colorBlue = 'blue';
  static const String colorPink = 'pink';
  static const String colorGreen = 'green';

  static const String fitCover = 'cover';
  static const String fitContain = 'contain';

  static const String fadeNone = 'none';
  static const String fadeLight = 'light';
  static const String fadeHeavy = 'heavy';

  static const String cardTypeSolid = 'solid';
  static const String cardTypePreset = 'preset';
  static const String cardTypeImage = 'image';

  static const String cardPresetNone = 'none';
  static const String cardPresetPaw = 'paw_soft';
  static const String cardPresetLeaf = 'leaf_soft';
  static const String cardPresetCat = 'cat_line';
  static const String cardPresetHome = 'home_soft';
  static const String cardPresetGeo = 'geo_soft';

  static const String cardAssetFolder = 'assets/daily_care/card_backgrounds';

  static const List<DailyCareCardBackgroundPreset> cardPresets =
      <DailyCareCardBackgroundPreset>[
        DailyCareCardBackgroundPreset(key: cardPresetNone, label: '無圖 / 純白'),
        DailyCareCardBackgroundPreset(
          key: cardPresetPaw,
          label: '淡腳印',
          assetPath: '$cardAssetFolder/paw_soft.png',
        ),
        DailyCareCardBackgroundPreset(
          key: cardPresetLeaf,
          label: '淡葉子',
          assetPath: '$cardAssetFolder/leaf_soft.png',
        ),
        DailyCareCardBackgroundPreset(
          key: cardPresetCat,
          label: '淡貓咪線稿',
          assetPath: '$cardAssetFolder/cat_line.png',
        ),
        DailyCareCardBackgroundPreset(
          key: cardPresetHome,
          label: '淡居家',
          assetPath: '$cardAssetFolder/home_soft.png',
        ),
        DailyCareCardBackgroundPreset(
          key: cardPresetGeo,
          label: '淡幾何',
          assetPath: '$cardAssetFolder/geo_soft.png',
        ),
      ];

  static const int sessionLabelMaxLength = 12;

  static List<DailyCareCardBackgroundPreset> get builtInVisuals {
    return cardPresets
        .where((DailyCareCardBackgroundPreset item) => item.hasAsset)
        .toList();
  }

  static DailyCareCardBackgroundPreset? cardPresetByKey(String key) {
    for (final DailyCareCardBackgroundPreset preset in cardPresets) {
      if (preset.key == key) {
        return preset;
      }
    }
    return null;
  }
}

/// 系統內建卡片背景（Firestore 只存 key，不存 asset URL）
class DailyCareCardBackgroundPreset {
  const DailyCareCardBackgroundPreset({
    required this.key,
    required this.label,
    this.assetPath = '',
  });

  final String key;
  final String label;
  final String assetPath;

  bool get hasAsset => assetPath.trim().isNotEmpty;
}

/// 🐾 每日照護紀錄設定
class DailyCareSettingModel {
  const DailyCareSettingModel({
    this.legacyJournalSnapshot = const {},
    this.enabled = false,
    this.sessionCount = 2,
    this.sessionLabels = const <String>[],
    this.enabledFields = const <String>[
      'water',
      'dryFood',
      'wetFood',
      'snack',
      'wandToy',
      'scratchBoard',
      'jumpPlatform',
      'toyBall',
      'catHouse',
      'catnip',
      'silverVine',
      'catGrass',
      'generalNote',
      'petNotes',
    ],
    this.customFields = const <DailyCareCustomField>[],
    this.photoEnabled = true,
    this.stayReportMode = DailyCareReportMode.includedFixed,
    this.stayPhotosIncluded = 3,
    this.stayAddonUpgradeEnabled = false,
    this.stayOfferQuotas = const <String, DailyCareOfferQuota>{},
    this.stayPaidPlan = const DailyCarePaidPlan(),
    this.daycarePaidPlan = const DailyCarePaidPlan(
      chargeUnit: DailyCareReportMode.chargePerVisit,
    ),
    this.logoVisible = true,
    this.logoAlign = 'left',
    this.logoSize = 36,
    this.titleFontSize = 18,
    this.bodyFontSize = 14,
    this.textColorKey = 'ink',
    this.accentColorKey = 'brown',
    this.iconSize = 18,
    this.iconColorKey = 'brown',
    this.categoryIcons = const <String, String>{},
    this.journalTemplate = '',
    this.cardRadius = 16,
    this.cardPadding = 12,
    this.cardGap = 12,
    this.showCardBorder = true,
    this.photoRadius = 10,
    this.daycareEnabled = false,
    this.daycareSessionCount = 1,
    this.daycareSessionLabels = const <String>[],
    this.daycareReportMode = DailyCareReportMode.includedFixed,
    this.daycarePhotosIncluded = 3,
    this.daycareAddonUpgradeEnabled = false,
    this.daycareOfferQuotas = const <String, DailyCareOfferQuota>{},
    this.revision = 0,
    this.downloadHoursAfterCheckout = 24,
    this.backgroundType = DailyCareJournalTheme.typeSystem,
    this.backgroundColorKey = DailyCareJournalTheme.colorDefault,
    this.backgroundImageUrl = '',
    this.backgroundImagePath = '',
    this.backgroundImageFit = DailyCareJournalTheme.fitCover,
    this.backgroundImageFade = DailyCareJournalTheme.fadeLight,
    this.cardBackgroundType = DailyCareJournalTheme.cardTypeSolid,
    this.cardBackgroundPreset = DailyCareJournalTheme.cardPresetNone,
    this.cardBackgroundImageUrl = '',
    this.cardBackgroundImagePath = '',
    this.cardBackgroundImageFit = DailyCareJournalTheme.fitCover,
    this.cardBackgroundImageFade = DailyCareJournalTheme.fadeLight,
    this.pageBackgroundSource = '',
    this.pageBackgroundAssetId = '',
    this.cardDefaultSurfaceMode = '',
    this.cardDefaultBackgroundAssetId = '',
    this.journalDisplay = const DailyCareJournalDisplayFlags(),
    this.journalCards = const <String, DailyCareJournalCardLayout>{},
    this.journalHeader = const DailyCareJournalHeaderStyle(),
  });

  /// 是否啟用每日照護紀錄
  final Map<String, dynamic> legacyJournalSnapshot;
  final bool enabled;

  /// 每房每天需要填寫幾次（1 / 2 / 3）
  ///
  /// 資料只認 sessionIndex，不認顯示名稱。
  final int sessionCount;

  /// 照護紀錄顯示名稱
  ///
  /// index 對應 sessionIndex，不可用名稱當 ID。
  /// 舊店家已有自訂值（含上午場／下午場／晚上場）會原樣保留。
  /// 沒有 sessionLabels 或欄位空白時，才用中性 fallback。
  final List<String> sessionLabels;

  /// 日誌背景類型：system / color / image
  final String backgroundType;

  /// 內建色卡 key：default / warm / blue / pink / green
  final String backgroundColorKey;

  /// 自訂背景圖片下載網址
  final String backgroundImageUrl;

  /// 自訂背景圖片 Storage path，刪除時優先使用
  final String backgroundImagePath;

  /// 背景圖片顯示：cover / contain
  final String backgroundImageFit;

  /// 背景圖片淡化：none / light / heavy
  final String backgroundImageFade;

  /// 內容卡片背景：solid / preset / image
  final String cardBackgroundType;

  /// 系統內建卡片背景 key（不含 asset URL）
  final String cardBackgroundPreset;

  /// 店家自訂卡片背景下載網址（所有內容卡片共用）
  final String cardBackgroundImageUrl;

  /// 店家自訂卡片背景 Storage path
  final String cardBackgroundImagePath;

  /// 卡片圖片顯示：cover / contain
  final String cardBackgroundImageFit;

  /// 卡片圖片淡化：none / light / heavy
  final String cardBackgroundImageFade;

  /// 整頁背景來源：system / color / library；空白表示沿用舊 backgroundType
  final String pageBackgroundSource;

  /// 平台圖庫整頁背景 asset ID
  final String pageBackgroundAssetId;

  /// 卡片預設外觀：solid / transparent / frosted / library；空白表示沿用舊 cardBackgroundType
  final String cardDefaultSurfaceMode;

  /// 平台圖庫卡片預設背景 asset ID
  final String cardDefaultBackgroundAssetId;

  /// 店家選擇要填寫的系統內建照護欄位
  final List<String> enabledFields;

  bool isCareFieldEnabled(String key) {
    if (DailyCareReportFormat.isAlwaysOn(key)) {
      return true;
    }
    return enabledFields.contains(key);
  }

  /// 店家自行新增的照護欄位
  ///
  /// 例如：
  /// 吃藥
  /// 梳毛
  /// 精神狀況
  final List<DailyCareCustomField> customFields;

  /// 是否啟用照護照片
  final bool photoEnabled;

  /// 住宿回報模式：固定／依房型／付費加購。舊資料預設固定提供。
  final String stayReportMode;

  /// 住宿每天基本包含照片張數（不含加購；仍受平台每房每日 6 張上限）
  final int stayPhotosIncluded;

  /// 固定或依房型模式是否另提供加購升級
  final bool stayAddonUpgradeEnabled;

  final Map<String, DailyCareOfferQuota> stayOfferQuotas;

  final DailyCarePaidPlan stayPaidPlan;
  final DailyCarePaidPlan daycarePaidPlan;

  final bool logoVisible;
  final String logoAlign;
  final double logoSize;
  final double titleFontSize;
  final double bodyFontSize;
  final String textColorKey;
  final String accentColorKey;
  final double iconSize;
  final String iconColorKey;
  final Map<String, String> categoryIcons;
  final double cardRadius;
  final double cardPadding;
  final double cardGap;

  /// Customer journal layout; empty keeps the existing layout.
  final String journalTemplate;
  final bool showCardBorder;
  final double photoRadius;

  /// 是否對安親訂單啟用照護回報（與住宿 enabled 完全獨立）。
  final bool daycareEnabled;

  /// 每筆安親回報次數（1 / 2 / 3），名稱共用 sessionLabels 第 1～3 個
  final int daycareSessionCount;

  /// 安親場次名稱；空白時沿用住宿 sessionLabels
  final List<String> daycareSessionLabels;

  /// 安親回報模式
  final String daycareReportMode;

  /// 每筆安親基本包含照片張數
  final int daycarePhotosIncluded;

  final bool daycareAddonUpgradeEnabled;

  /// 安親房型或方案 ID → 額度
  final Map<String, DailyCareOfferQuota> daycareOfferQuotas;

  /// 樂觀鎖：避免無提示覆蓋其他員工剛儲存的設定
  final int revision;

  /// 舊設定欄位。照護照片保存已固定 24 小時，期限計算不再讀這個值。
  final int downloadHoursAfterCheckout;

  /// 客戶端日誌頁首與區塊顯示開關（舊資料缺欄視為全部開啟）
  final DailyCareJournalDisplayFlags journalDisplay;

  /// 回報卡片編排；空 map 時套用預設編排
  final Map<String, DailyCareJournalCardLayout> journalCards;

  /// 日期／場次／房間基本資訊的頁首卡片外觀
  final DailyCareJournalHeaderStyle journalHeader;

  Map<String, DailyCareJournalCardLayout> get resolvedJournalCards {
    return DailyCareJournalCardLayout.mapFrom(
      journalCards.isEmpty
          ? null
          : DailyCareJournalCardLayout.mapToFirestore(journalCards),
    );
  }

  /// 從 Firestore Map 建立設定
  factory DailyCareSettingModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const DailyCareSettingModel();
    }

    final Object? rawFields = map['enabledFields'];
    final Object? rawCustomFields = map['customFields'];
    final int sessionCount = _readSessionCount(map['sessionCount']);
    final int daycareSessionCount = _readDaycareSessionCount(
      map['daycareSessionCount'],
    );

    return DailyCareSettingModel(
      legacyJournalSnapshot: map['legacyJournalSnapshot'] is Map
          ? Map<String, dynamic>.from(map['legacyJournalSnapshot'] as Map)
          : const {},
      enabled: map['enabled'] is bool ? map['enabled'] as bool : false,

      sessionCount: sessionCount,
      sessionLabels: _readStoredSessionLabels(map['sessionLabels']),
      backgroundType: _readBackgroundType(map['backgroundType']),
      backgroundColorKey: _readBackgroundColorKey(map['backgroundColorKey']),
      backgroundImageUrl: _readString(map['backgroundImageUrl']),
      backgroundImagePath: _readString(map['backgroundImagePath']),
      backgroundImageFit: _readBackgroundFit(map['backgroundImageFit']),
      backgroundImageFade: _readBackgroundFade(map['backgroundImageFade']),
      cardBackgroundType: _readCardBackgroundType(map['cardBackgroundType']),
      cardBackgroundPreset: _readCardBackgroundPreset(
        map['cardBackgroundPreset'],
      ),
      cardBackgroundImageUrl: _readString(map['cardBackgroundImageUrl']),
      cardBackgroundImagePath: _readString(map['cardBackgroundImagePath']),
      cardBackgroundImageFit: _readBackgroundFit(map['cardBackgroundImageFit']),
      cardBackgroundImageFade: _readBackgroundFade(
        map['cardBackgroundImageFade'],
      ),
      pageBackgroundSource: _readPageBackgroundSource(
        map['pageBackgroundSource'],
      ),
      pageBackgroundAssetId: _readString(map['pageBackgroundAssetId']),
      cardDefaultSurfaceMode: _readCardDefaultSurfaceMode(
        map['cardDefaultSurfaceMode'],
      ),
      cardDefaultBackgroundAssetId: _readString(
        map['cardDefaultBackgroundAssetId'],
      ),

      enabledFields: DailyCareReportFormat.persistableEnabledFields(
        rawFields is List
            ? rawFields.whereType<String>()
            : const DailyCareSettingModel().enabledFields,
      ),

      customFields: rawCustomFields is List
          ? rawCustomFields
                .whereType<Map>()
                .map(
                  (Map value) => DailyCareCustomField.fromMap(
                    Map<String, dynamic>.from(value),
                  ),
                )
                .where(
                  (DailyCareCustomField field) =>
                      field.id.isNotEmpty && field.label.isNotEmpty,
                )
                .toList()
          : const <DailyCareCustomField>[],

      photoEnabled: map['photoEnabled'] is bool
          ? map['photoEnabled'] as bool
          : true,
      stayReportMode: DailyCareReportMode.normalize(
        map['stayReportMode']?.toString(),
      ),
      stayPhotosIncluded: _readPhotoQuota(
        map['stayPhotosIncluded'],
        fallback: 3,
      ),
      stayAddonUpgradeEnabled: map['stayAddonUpgradeEnabled'] == true,
      stayOfferQuotas: DailyCareOfferQuota.mapFrom(map['stayOfferQuotas']),
      stayPaidPlan: DailyCarePaidPlan.fromMap(
        map['stayPaidPlan'] is Map
            ? Map<String, dynamic>.from(map['stayPaidPlan'] as Map)
            : null,
      ),
      daycarePaidPlan: DailyCarePaidPlan.fromMap(
        map['daycarePaidPlan'] is Map
            ? Map<String, dynamic>.from(map['daycarePaidPlan'] as Map)
            : <String, dynamic>{
                'chargeUnit': DailyCareReportMode.chargePerVisit,
              },
      ),
      logoVisible: map['logoVisible'] != false,
      textColorKey: (map['textColorKey'] ?? 'ink').toString(),
      accentColorKey: (map['accentColorKey'] ?? 'brown').toString(),
      iconSize: _readDouble(map['iconSize'], 18, min: 14, max: 28),
      iconColorKey: (map['iconColorKey'] ?? 'brown').toString(),
      categoryIcons: _readStringMap(map['categoryIcons']),
      cardRadius: _readDouble(map['cardRadius'], 16, min: 8, max: 28),
      cardPadding: _readDouble(map['cardPadding'], 12, min: 8, max: 24),
      journalTemplate: map['journalTemplate']?.toString() ?? '',
      cardGap: _readDouble(map['cardGap'], 12, min: 4, max: 24),
      showCardBorder: map['showCardBorder'] != false,
      photoRadius: _readDouble(map['photoRadius'], 10, min: 0, max: 20),
      daycareEnabled: map['daycareEnabled'] == true,
      daycareSessionCount: daycareSessionCount,
      daycareSessionLabels: _readStoredSessionLabels(
        map['daycareSessionLabels'],
      ),
      daycareReportMode: DailyCareReportMode.normalize(
        map['daycareReportMode']?.toString(),
      ),
      daycarePhotosIncluded: _readPhotoQuota(
        map['daycarePhotosIncluded'],
        fallback: 3,
      ),
      daycareAddonUpgradeEnabled: map['daycareAddonUpgradeEnabled'] == true,
      daycareOfferQuotas: DailyCareOfferQuota.mapFrom(
        map['daycareOfferQuotas'],
      ),
      revision: map['revision'] is num ? (map['revision'] as num).round() : 0,

      downloadHoursAfterCheckout: _readDownloadHours(
        map['downloadHoursAfterCheckout'],
      ),
      journalDisplay: DailyCareJournalDisplayFlags.fromMap(
        map['journalDisplay'] is Map
            ? Map<String, dynamic>.from(map['journalDisplay'] as Map)
            : null,
      ),
      journalCards: DailyCareJournalCardLayout.mapFrom(map['journalCards']),
      journalHeader: DailyCareJournalHeaderStyle.fromMap(map['journalHeader']),
    );
  }

  /// 轉成 Firestore Map
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (legacyJournalSnapshot.isNotEmpty)
        'legacyJournalSnapshot': legacyJournalSnapshot,
      'enabled': enabled,
      'sessionCount': sessionCount,
      'sessionLabels': List<String>.generate(3, sessionLabelAt),
      'backgroundType': backgroundType,
      'backgroundColorKey': backgroundColorKey,
      'backgroundImageUrl': backgroundImageUrl,
      'backgroundImagePath': backgroundImagePath,
      'backgroundImageFit': backgroundImageFit,
      'backgroundImageFade': backgroundImageFade,
      'cardBackgroundType': cardBackgroundType,
      'cardBackgroundPreset': cardBackgroundPreset,
      'cardBackgroundImageUrl': cardBackgroundImageUrl,
      'cardBackgroundImagePath': cardBackgroundImagePath,
      'cardBackgroundImageFit': cardBackgroundImageFit,
      'cardBackgroundImageFade': cardBackgroundImageFade,
      'pageBackgroundSource': pageBackgroundSource,
      'pageBackgroundAssetId': pageBackgroundAssetId,
      'cardDefaultSurfaceMode': cardDefaultSurfaceMode,
      'cardDefaultBackgroundAssetId': cardDefaultBackgroundAssetId,
      'enabledFields': DailyCareReportFormat.persistableEnabledFields(
        enabledFields,
      ),
      'customFields': customFields
          .map((DailyCareCustomField field) => field.toMap())
          .toList(),
      'photoEnabled': photoEnabled,
      'stayReportMode': stayReportMode,
      'stayPhotosIncluded': stayPhotosIncluded,
      'stayAddonUpgradeEnabled': stayAddonUpgradeEnabled,
      'stayOfferQuotas': DailyCareOfferQuota.mapToFirestore(stayOfferQuotas),
      'stayPaidPlan': stayPaidPlan.toMap(),
      'daycarePaidPlan': daycarePaidPlan.toMap(),
      'logoVisible': logoVisible,
      'textColorKey': textColorKey,
      'accentColorKey': accentColorKey,
      'iconSize': iconSize,
      'iconColorKey': iconColorKey,
      'categoryIcons': categoryIcons,
      'cardRadius': cardRadius,
      'cardPadding': cardPadding,
      'journalTemplate': journalTemplate,
      'cardGap': cardGap,
      'showCardBorder': showCardBorder,
      'photoRadius': photoRadius,
      'daycareEnabled': daycareEnabled,
      'daycareSessionCount': daycareSessionCount,
      'daycareSessionLabels': List<String>.generate(3, daycareSessionLabelAt),
      'daycareReportMode': daycareReportMode,
      'daycarePhotosIncluded': daycarePhotosIncluded,
      'daycareAddonUpgradeEnabled': daycareAddonUpgradeEnabled,
      'daycareOfferQuotas': DailyCareOfferQuota.mapToFirestore(
        daycareOfferQuotas,
      ),
      'revision': revision,
      'downloadHoursAfterCheckout': downloadHoursAfterCheckout,
      'journalDisplay': journalDisplay.toMap(),
      'journalCards': DailyCareJournalCardLayout.mapToFirestore(
        resolvedJournalCards,
      ),
      'journalHeader': journalHeader.toMap(),
    };
  }

  /// 複製設定並修改部分內容
  DailyCareSettingModel copyWith({
    bool? enabled,
    int? sessionCount,
    List<String>? sessionLabels,
    List<String>? enabledFields,
    List<DailyCareCustomField>? customFields,
    bool? photoEnabled,
    String? stayReportMode,
    int? stayPhotosIncluded,
    bool? stayAddonUpgradeEnabled,
    Map<String, DailyCareOfferQuota>? stayOfferQuotas,
    DailyCarePaidPlan? stayPaidPlan,
    DailyCarePaidPlan? daycarePaidPlan,
    bool? logoVisible,
    String? logoAlign,
    double? logoSize,
    double? titleFontSize,
    double? bodyFontSize,
    String? textColorKey,
    String? accentColorKey,
    double? iconSize,
    String? iconColorKey,
    Map<String, String>? categoryIcons,
    double? cardRadius,
    double? cardPadding,
    String? journalTemplate,
    double? cardGap,
    bool? showCardBorder,
    double? photoRadius,
    bool? daycareEnabled,
    int? daycareSessionCount,
    List<String>? daycareSessionLabels,
    String? daycareReportMode,
    int? daycarePhotosIncluded,
    bool? daycareAddonUpgradeEnabled,
    Map<String, DailyCareOfferQuota>? daycareOfferQuotas,
    int? revision,
    int? downloadHoursAfterCheckout,
    String? backgroundType,
    String? backgroundColorKey,
    String? backgroundImageUrl,
    String? backgroundImagePath,
    String? backgroundImageFit,
    String? backgroundImageFade,
    String? cardBackgroundType,
    String? cardBackgroundPreset,
    String? cardBackgroundImageUrl,
    String? cardBackgroundImagePath,
    String? cardBackgroundImageFit,
    String? cardBackgroundImageFade,
    String? pageBackgroundSource,
    String? pageBackgroundAssetId,
    String? cardDefaultSurfaceMode,
    String? cardDefaultBackgroundAssetId,
    DailyCareJournalDisplayFlags? journalDisplay,
    Map<String, DailyCareJournalCardLayout>? journalCards,
    DailyCareJournalHeaderStyle? journalHeader,
  }) {
    return DailyCareSettingModel(
      legacyJournalSnapshot: legacyJournalSnapshot,
      enabled: enabled ?? this.enabled,
      sessionCount: sessionCount ?? this.sessionCount,
      sessionLabels: sessionLabels ?? this.sessionLabels,
      enabledFields: enabledFields ?? this.enabledFields,
      customFields: customFields ?? this.customFields,
      photoEnabled: photoEnabled ?? this.photoEnabled,
      stayReportMode: stayReportMode ?? this.stayReportMode,
      stayPhotosIncluded: stayPhotosIncluded ?? this.stayPhotosIncluded,
      stayAddonUpgradeEnabled:
          stayAddonUpgradeEnabled ?? this.stayAddonUpgradeEnabled,
      stayOfferQuotas: stayOfferQuotas ?? this.stayOfferQuotas,
      stayPaidPlan: stayPaidPlan ?? this.stayPaidPlan,
      daycarePaidPlan: daycarePaidPlan ?? this.daycarePaidPlan,
      logoVisible: logoVisible ?? this.logoVisible,
      logoAlign: logoAlign ?? this.logoAlign,
      logoSize: logoSize ?? this.logoSize,
      titleFontSize: titleFontSize ?? this.titleFontSize,
      bodyFontSize: bodyFontSize ?? this.bodyFontSize,
      textColorKey: textColorKey ?? this.textColorKey,
      accentColorKey: accentColorKey ?? this.accentColorKey,
      iconSize: iconSize ?? this.iconSize,
      iconColorKey: iconColorKey ?? this.iconColorKey,
      categoryIcons: categoryIcons ?? this.categoryIcons,
      cardRadius: cardRadius ?? this.cardRadius,
      cardPadding: cardPadding ?? this.cardPadding,
      journalTemplate: journalTemplate ?? this.journalTemplate,
      cardGap: cardGap ?? this.cardGap,
      showCardBorder: showCardBorder ?? this.showCardBorder,
      photoRadius: photoRadius ?? this.photoRadius,
      daycareEnabled: daycareEnabled ?? this.daycareEnabled,
      daycareSessionCount: daycareSessionCount ?? this.daycareSessionCount,
      daycareSessionLabels: daycareSessionLabels ?? this.daycareSessionLabels,
      daycareReportMode: daycareReportMode ?? this.daycareReportMode,
      daycarePhotosIncluded:
          daycarePhotosIncluded ?? this.daycarePhotosIncluded,
      daycareAddonUpgradeEnabled:
          daycareAddonUpgradeEnabled ?? this.daycareAddonUpgradeEnabled,
      daycareOfferQuotas: daycareOfferQuotas ?? this.daycareOfferQuotas,
      revision: revision ?? this.revision,
      downloadHoursAfterCheckout:
          downloadHoursAfterCheckout ?? this.downloadHoursAfterCheckout,
      backgroundType: backgroundType ?? this.backgroundType,
      backgroundColorKey: backgroundColorKey ?? this.backgroundColorKey,
      backgroundImageUrl: backgroundImageUrl ?? this.backgroundImageUrl,
      backgroundImagePath: backgroundImagePath ?? this.backgroundImagePath,
      backgroundImageFit: backgroundImageFit ?? this.backgroundImageFit,
      backgroundImageFade: backgroundImageFade ?? this.backgroundImageFade,
      cardBackgroundType: cardBackgroundType ?? this.cardBackgroundType,
      cardBackgroundPreset: cardBackgroundPreset ?? this.cardBackgroundPreset,
      cardBackgroundImageUrl:
          cardBackgroundImageUrl ?? this.cardBackgroundImageUrl,
      cardBackgroundImagePath:
          cardBackgroundImagePath ?? this.cardBackgroundImagePath,
      cardBackgroundImageFit:
          cardBackgroundImageFit ?? this.cardBackgroundImageFit,
      cardBackgroundImageFade:
          cardBackgroundImageFade ?? this.cardBackgroundImageFade,
      pageBackgroundSource: pageBackgroundSource ?? this.pageBackgroundSource,
      pageBackgroundAssetId:
          pageBackgroundAssetId ?? this.pageBackgroundAssetId,
      cardDefaultSurfaceMode:
          cardDefaultSurfaceMode ?? this.cardDefaultSurfaceMode,
      cardDefaultBackgroundAssetId:
          cardDefaultBackgroundAssetId ?? this.cardDefaultBackgroundAssetId,
      journalDisplay: journalDisplay ?? this.journalDisplay,
      journalCards: journalCards ?? this.journalCards,
      journalHeader: journalHeader ?? this.journalHeader,
    );
  }

  /// 店家寫入：只存平台圖庫 asset ID。缺 ID 時安全改回系統／跟隨，不讓整份設定儲存失敗。
  DailyCareSettingModel forShopWrite() {
    String pageSource = pageBackgroundSource.trim();
    String pageId = pageBackgroundAssetId.trim();
    if (pageSource == DailyCareJournalTheme.pageSourceLibrary &&
        pageId.isEmpty) {
      pageSource = DailyCareJournalTheme.pageSourceSystem;
    }
    String cardMode = cardDefaultSurfaceMode.trim();
    String cardId = cardDefaultBackgroundAssetId.trim();
    if (cardMode == DailyCareJournalCardStyle.surfaceLibrary &&
        cardId.isEmpty) {
      cardMode = DailyCareJournalCardStyle.surfaceSolid;
    }
    final Map<String, DailyCareJournalCardLayout> cards =
        <String, DailyCareJournalCardLayout>{};
    for (final MapEntry<String, DailyCareJournalCardLayout> entry
        in resolvedJournalCards.entries) {
      DailyCareJournalCardLayout card = entry.value;
      final String assetId = card.backgroundAssetId.trim();
      if (card.surfaceMode == DailyCareJournalCardStyle.surfaceLibrary &&
          assetId.isEmpty) {
        card = card.copyWith(
          surfaceMode: DailyCareJournalCardStyle.surfaceFollow,
          backgroundAssetId: '',
        );
      } else {
        card = card.copyWith(backgroundAssetId: assetId);
      }
      cards[entry.key] = card;
    }
    return copyWith(
      pageBackgroundSource: pageSource,
      pageBackgroundAssetId: pageId,
      cardDefaultSurfaceMode: cardMode,
      cardDefaultBackgroundAssetId: cardId,
      journalCards: cards,
    );
  }

  /// 依 sessionCount 回傳完整顯示名稱（含舊資料 fallback）
  List<String> resolvedSessionLabels() {
    return List<String>.generate(sessionCount, sessionLabelAt);
  }

  /// 安親回報名稱：優先用安親專用名稱，否則共用住宿場次名稱
  List<String> resolvedDaycareSessionLabels() {
    return List<String>.generate(daycareSessionCount, daycareSessionLabelAt);
  }

  List<String> resolvedStaySessionLabelsForCount(int count) {
    final int n = count < 1 ? 0 : (count > 3 ? 3 : count);
    return List<String>.generate(n, sessionLabelAt);
  }

  List<String> resolvedDaycareSessionLabelsForCount(int count) {
    final int n = count < 1 ? 0 : (count > 3 ? 3 : count);
    return List<String>.generate(n, daycareSessionLabelAt);
  }

  String daycareSessionLabelAt(int sessionIndex) {
    if (sessionIndex >= 0 && sessionIndex < daycareSessionLabels.length) {
      final String label = daycareSessionLabels[sessionIndex].trim();
      if (label.isNotEmpty) {
        return label;
      }
    }
    return sessionLabelAt(sessionIndex);
  }

  /// 以 index 取顯示名稱，不受住宿每天次數截斷，安親可共用第 3 個名稱
  String sessionLabelAt(int sessionIndex) {
    if (sessionIndex >= 0 && sessionIndex < sessionLabels.length) {
      final String label = sessionLabels[sessionIndex].trim();
      if (label.isNotEmpty) {
        return label;
      }
    }
    return fallbackSessionLabel(sessionIndex);
  }

  /// 以 sessionIndex 取顯示名稱，舊紀錄仍靠 index 對應
  String sessionLabel(int sessionIndex) {
    return sessionLabelAt(sessionIndex);
  }

  bool get hasCustomBackgroundImage {
    if (resolvedPageBackgroundSource ==
            DailyCareJournalTheme.pageSourceLibrary &&
        pageBackgroundAssetId.trim().isNotEmpty) {
      return true;
    }
    return backgroundType == DailyCareJournalTheme.typeImage &&
        backgroundImageUrl.trim().isNotEmpty;
  }

  bool get hasCustomCardBackgroundImage {
    return cardBackgroundType == DailyCareJournalTheme.cardTypeImage &&
        cardBackgroundImageUrl.trim().isNotEmpty;
  }

  DailyCareCardBackgroundPreset get resolvedCardPreset {
    return DailyCareJournalTheme.cardPresetByKey(cardBackgroundPreset) ??
        DailyCareJournalTheme.cardPresets.first;
  }

  /// 內容卡片是否要畫圖案／自訂圖（純色則否）
  /// 自訂圖以 URL 為準；內建圖即使還沒放 asset 也要能畫 fallback。
  bool get hasCardBackgroundVisual {
    if (resolvedCardDefaultSurfaceMode ==
            DailyCareJournalCardStyle.surfaceLibrary &&
        cardDefaultBackgroundAssetId.trim().isNotEmpty) {
      return true;
    }
    if (cardBackgroundType == DailyCareJournalTheme.cardTypeSolid) {
      return false;
    }
    if (hasCustomCardBackgroundImage) {
      return true;
    }
    if (cardBackgroundType == DailyCareJournalTheme.cardTypePreset) {
      return cardBackgroundPreset != DailyCareJournalTheme.cardPresetNone;
    }
    return cardBackgroundImageUrl.trim().isNotEmpty;
  }

  /// 單卡若選平台內建，只用 preset key，不用店家自訂圖。
  String get resolvedPageBackgroundSource {
    final String source = pageBackgroundSource.trim();
    if (source == DailyCareJournalTheme.pageSourceLibrary ||
        source == DailyCareJournalTheme.pageSourceColor ||
        source == DailyCareJournalTheme.pageSourceSystem) {
      return source;
    }
    if (backgroundType == DailyCareJournalTheme.typeColor) {
      return DailyCareJournalTheme.pageSourceColor;
    }
    return DailyCareJournalTheme.pageSourceSystem;
  }

  String get resolvedCardDefaultSurfaceMode {
    final String mode = cardDefaultSurfaceMode.trim();
    if (mode == DailyCareJournalCardStyle.surfaceTransparent ||
        mode == DailyCareJournalCardStyle.surfaceFrosted ||
        mode == DailyCareJournalCardStyle.surfaceLibrary ||
        mode == DailyCareJournalCardStyle.surfaceSolid) {
      return mode;
    }
    return cardBackgroundType;
  }

  DailyCareSettingModel visualForCard(DailyCareJournalCardLayout layout) {
    if (layout.followsSharedBackground) {
      return this;
    }
    if (layout.resolvedSurfaceMode ==
        DailyCareJournalCardStyle.surfaceLibrary) {
      return copyWith(
        cardDefaultSurfaceMode: DailyCareJournalCardStyle.surfaceLibrary,
        cardDefaultBackgroundAssetId: layout.backgroundAssetId,
        cardBackgroundType: DailyCareJournalTheme.cardTypeSolid,
        cardBackgroundImageUrl: '',
        cardBackgroundImagePath: '',
      );
    }
    if (layout.resolvedSurfaceMode ==
            DailyCareJournalCardStyle.surfaceTransparent ||
        layout.resolvedSurfaceMode ==
            DailyCareJournalCardStyle.surfaceFrosted ||
        layout.resolvedSurfaceMode == DailyCareJournalCardStyle.surfaceSolid) {
      return copyWith(
        cardDefaultSurfaceMode: layout.resolvedSurfaceMode,
        cardBackgroundType: DailyCareJournalTheme.cardTypeSolid,
        cardBackgroundImageUrl: '',
        cardBackgroundImagePath: '',
      );
    }
    final DailyCareCardBackgroundPreset? preset =
        DailyCareJournalTheme.cardPresetByKey(layout.backgroundPreset);
    if (preset == null || !preset.hasAsset) {
      return this;
    }
    return copyWith(
      cardBackgroundType: DailyCareJournalTheme.cardTypePreset,
      cardBackgroundPreset: preset.key,
      cardBackgroundImageUrl: '',
      cardBackgroundImagePath: '',
    );
  }

  BoxFit resolvedCardImageFit() {
    return cardBackgroundImageFit == DailyCareJournalTheme.fitContain
        ? BoxFit.contain
        : BoxFit.cover;
  }

  /// 卡片白色 overlay：原圖清楚可見；淡化為預設；很淡才接近白卡。
  /// longText：今日概況略多遮罩，但不蓋成純白。
  double resolvedCardOverlayOpacity({bool longText = false}) {
    final double base = switch (cardBackgroundImageFade) {
      DailyCareJournalTheme.fadeNone => 0.22,
      DailyCareJournalTheme.fadeHeavy => 0.70,
      _ => 0.42,
    };
    if (!longText) {
      return base;
    }
    return (base + 0.10).clamp(0.22, 0.80).toDouble();
  }

  Color backgroundColor() {
    switch (backgroundColorKey) {
      case DailyCareJournalTheme.colorWarm:
        return const Color(0xFFF6EFE4);
      case DailyCareJournalTheme.colorBlue:
        return const Color(0xFFE8F1F8);
      case DailyCareJournalTheme.colorPink:
        return const Color(0xFFF8E9EE);
      case DailyCareJournalTheme.colorGreen:
        return const Color(0xFFE8F3EA);
      case DailyCareJournalTheme.colorDefault:
      default:
        return const Color(0xFFF5F6F8);
    }
  }

  Color resolvedPageColor() {
    if (backgroundType == DailyCareJournalTheme.typeColor) {
      return backgroundColor();
    }
    return const Color(0xFFF6EFE4);
  }

  BoxFit resolvedImageFit() {
    return backgroundImageFit == DailyCareJournalTheme.fitContain
        ? BoxFit.contain
        : BoxFit.cover;
  }

  double resolvedImageOverlayOpacity() {
    switch (backgroundImageFade) {
      case DailyCareJournalTheme.fadeNone:
        return 0.32;
      case DailyCareJournalTheme.fadeHeavy:
        return 0.66;
      case DailyCareJournalTheme.fadeLight:
      default:
        return 0.48;
    }
  }

  /// 頁面圖淡化用暖米色，避免洗成冷灰。
  Color resolvedPageOverlayColor() {
    return const Color(
      0xFFFFF9F1,
    ).withValues(alpha: resolvedImageOverlayOpacity());
  }

  /// 缺少自訂名稱時的中性 fallback，不綁早中晚。
  static String fallbackSessionLabel(int sessionIndex) {
    return '第 ${sessionIndex + 1} 次照護';
  }

  static List<String> defaultSessionLabels(int sessionCount) {
    final int count = _readSessionCount(sessionCount);
    return List<String>.generate(count, fallbackSessionLabel);
  }

  /// 驗證每天填寫次數
  static int _readSessionCount(Object? value) {
    if (value is num) {
      final int result = value.toInt();

      if (result >= 1 && result <= 3) {
        return result;
      }
    }

    return 2;
  }

  /// 驗證退房後下載期限
  static int _readDownloadHours(Object? value) {
    if (value is num) {
      final int result = value.toInt();

      if (<int>[12, 24, 48, 72].contains(result)) {
        return result;
      }
    }

    return 24;
  }

  static String _readString(Object? value) {
    return value?.toString().trim() ?? '';
  }

  static List<String> _readStoredSessionLabels(Object? value) {
    if (value is! List) {
      return const <String>[];
    }
    return value
        .map((dynamic item) => item?.toString().trim() ?? '')
        .take(3)
        .toList();
  }

  static int _readDaycareSessionCount(Object? value) {
    if (value is num) {
      final int result = value.toInt();
      if (result >= 1 && result <= 3) {
        return result;
      }
    }
    return 1;
  }

  static int _readPhotoQuota(Object? value, {int fallback = 3}) {
    if (value is num) {
      final int result = value.round();
      if (result >= 0 &&
          result <= DailyCareReportMode.legacyMaxPhotosPerRoomPerDay) {
        return result;
      }
    }
    return fallback;
  }

  static String _readBackgroundType(Object? value) {
    final String type = _readString(value);
    if (type == DailyCareJournalTheme.typeColor ||
        type == DailyCareJournalTheme.typeImage ||
        type == DailyCareJournalTheme.typeSystem) {
      return type;
    }
    return DailyCareJournalTheme.typeSystem;
  }

  static String _readBackgroundColorKey(Object? value) {
    final String key = _readString(value);
    switch (key) {
      case DailyCareJournalTheme.colorWarm:
      case DailyCareJournalTheme.colorBlue:
      case DailyCareJournalTheme.colorPink:
      case DailyCareJournalTheme.colorGreen:
      case DailyCareJournalTheme.colorDefault:
        return key;
      default:
        return DailyCareJournalTheme.colorDefault;
    }
  }

  static String _readBackgroundFit(Object? value) {
    final String fit = _readString(value);
    if (fit == DailyCareJournalTheme.fitContain) {
      return DailyCareJournalTheme.fitContain;
    }
    return DailyCareJournalTheme.fitCover;
  }

  static String _readBackgroundFade(Object? value) {
    final String fade = _readString(value);
    if (fade == DailyCareJournalTheme.fadeNone ||
        fade == DailyCareJournalTheme.fadeHeavy) {
      return fade;
    }
    return DailyCareJournalTheme.fadeLight;
  }

  static String _readCardBackgroundType(Object? value) {
    final String type = _readString(value);
    if (type == DailyCareJournalTheme.cardTypePreset ||
        type == DailyCareJournalTheme.cardTypeImage ||
        type == DailyCareJournalTheme.cardTypeSolid) {
      return type;
    }
    return DailyCareJournalTheme.cardTypeSolid;
  }

  static String _readPageBackgroundSource(Object? value) {
    final String source = _readString(value);
    if (source == DailyCareJournalTheme.pageSourceLibrary ||
        source == DailyCareJournalTheme.pageSourceColor ||
        source == DailyCareJournalTheme.pageSourceSystem) {
      return source;
    }
    return '';
  }

  static String _readCardDefaultSurfaceMode(Object? value) {
    final String mode = _readString(value);
    if (mode == DailyCareJournalCardStyle.surfaceTransparent ||
        mode == DailyCareJournalCardStyle.surfaceFrosted ||
        mode == DailyCareJournalCardStyle.surfaceLibrary ||
        mode == DailyCareJournalCardStyle.surfaceSolid) {
      return mode;
    }
    return '';
  }

  static String _readCardBackgroundPreset(Object? value) {
    final String key = _readString(value);
    if (DailyCareJournalTheme.cardPresetByKey(key) != null) {
      return key;
    }
    return DailyCareJournalTheme.cardPresetNone;
  }

  static double _readDouble(
    Object? value,
    double fallback, {
    required double min,
    required double max,
  }) {
    final double parsed = value is num
        ? value.toDouble()
        : double.tryParse('$value') ?? fallback;
    if (parsed < min) {
      return min;
    }
    if (parsed > max) {
      return max;
    }
    return parsed;
  }

  static Map<String, String> _readStringMap(Object? raw) {
    if (raw is! Map) {
      return const <String, String>{};
    }
    return raw.map(
      (Object? key, Object? value) =>
          MapEntry<String, String>(key.toString(), value.toString()),
    );
  }
}
