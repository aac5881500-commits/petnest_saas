import '../models/daily_care_photo_composition.dart';
import '../models/daily_care_condition_tone.dart';
import 'daily_care_condition_text.dart';
// 檔案名稱：lib/core/widgets/daily_care_journal_renderer.dart
// 功能說明：客戶端正式回報頁與店主設定即時預覽共用的日誌內容呈現。
// 🐾 每日照護日誌內容 renderer（唯讀，不含 Scaffold / AppBar）

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/daily_care_journal_layout.dart';
import '../models/daily_care_photo_model.dart';
import '../models/daily_care_record_model.dart';
import '../models/daily_care_setting_model.dart';
import '../models/daily_care_stay_info.dart';
import 'daily_care_card_surface.dart';
import 'daily_care_illustrations.dart';
import 'platform_media_library_scope.dart';
import 'daily_care_photo_gallery.dart';
import 'daily_care_template_chrome.dart';
import 'daily_care_reference_report.dart';

class DailyCareJournalThemeTokens {
  DailyCareJournalThemeTokens._();

  static const Color primary = Color(0xFF2F5D50);
  static const Color cream = Color(0xFFFFF8EE);
  static const Color mint = Color(0xFFEAF4EC);
  static const Color blue = Color(0xFFE8F1F8);
  static const Color orange = Color(0xFFFFF1E6);
  static const Color pink = Color(0xFFF8E9EE);
  static const double contentMaxWidth = 430;

  /// 半寬卡成對排列所需最小內容寬；較窄時改滿寬，避免半寬溢位。
  static const double minHalfPairWidth = 310;

  static const Color headerInk = Color(0xFF3B2F27);

  static SystemUiOverlayStyle get systemOverlay => const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static Color fillOf(String colorKey) {
    switch (colorKey) {
      case DailyCareJournalCardStyle.colorCream:
        return cream;
      case DailyCareJournalCardStyle.colorMint:
        return mint;
      case DailyCareJournalCardStyle.colorBlue:
        return blue;
      case DailyCareJournalCardStyle.colorOrange:
        return orange;
      case DailyCareJournalCardStyle.colorPink:
        return pink;
      case DailyCareJournalCardStyle.colorTheme:
      default:
        return Colors.white.withValues(alpha: 0.94);
    }
  }
}

class DailyCareJournalScaffold extends StatelessWidget {
  const DailyCareJournalScaffold({
    super.key,
    required this.setting,
    required this.body,
    this.shopName = '',
    this.titleOverride,
    this.banner,
    this.leading,
    this.actions,
  });

  final DailyCareSettingModel setting;
  final Widget body;
  final String shopName;
  final String? titleOverride;
  final Widget? banner;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    const Color ink = DailyCareJournalThemeTokens.headerInk;
    const Color cream = DailyCareJournalThemeTokens.cream;
    final SystemUiOverlayStyle overlay =
        DailyCareJournalThemeTokens.systemOverlay;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: PlatformMediaLibraryScope(
        child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: setting.resolvedPageColor(),
          appBar: AppBar(
            systemOverlayStyle: overlay,
            centerTitle: true,
            leading: leading,
            actions: actions,
            title: Text(
              (titleOverride ?? shopName).trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            backgroundColor: cream.withValues(alpha: 0.88),
            foregroundColor: ink,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            iconTheme: const IconThemeData(
              color: DailyCareJournalThemeTokens.primary,
            ),
          ),
          body: Stack(
            children: <Widget>[
              Positioned.fill(
                child: DailyCareJournalPageBackground(setting: setting),
              ),
              Column(
                children: <Widget>[
                  SizedBox(
                    height: MediaQuery.paddingOf(context).top + kToolbarHeight,
                  ),
                  ?banner,
                  Expanded(child: body),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyCareJournalSessionTab {
  const DailyCareJournalSessionTab({
    required this.sessionIndex,
    required this.sessionName,
  });

  final int sessionIndex;
  final String sessionName;
}

class DailyCareJournalRenderer extends StatelessWidget {
  const DailyCareJournalRenderer({
    super.key,
    required this.setting,
    required this.stay,
    required this.dateKeys,
    required this.selectedDateKey,
    required this.sessionTabs,
    required this.selectedSessionIndex,
    required this.record,
    this.fallbackRoomName = '',
    this.photos = const <DailyCarePhotoModel>[],
    this.photosLoading = false,
    this.photosError = '',
    this.photosBoundToSelectedRecord = false,
    this.showPhotoSection = false,
    this.shopName = '',
    this.showShopHeading = false,
    this.shopLogoUrl = '',
    this.isDaycare = false,
    this.offerName = '',
    this.footer,
    this.onDateSelected,
    this.onSessionSelected,
    this.editFieldBuilder,
    this.editPhotoBuilder,
  });

  final Widget Function(String key, String label, Widget child)?
  editFieldBuilder;
  final Widget Function(
    BuildContext context,
    DailyCarePhotoModel photo,
    int index,
    double ratio,
  )?
  editPhotoBuilder;
  final DailyCareSettingModel setting;
  final DailyCareStayInfo stay;
  final List<String> dateKeys;
  final String selectedDateKey;
  final List<DailyCareJournalSessionTab> sessionTabs;
  final int selectedSessionIndex;
  final DailyCareRecordModel? record;
  final String fallbackRoomName;
  final List<DailyCarePhotoModel> photos;
  final bool photosLoading;
  final String photosError;
  final bool photosBoundToSelectedRecord;
  final bool showPhotoSection;
  final String shopName;

  /// 預覽把 AppBar 讓給「顧客端預覽」時，把店名放回內容頂端。
  final bool showShopHeading;
  final String shopLogoUrl;
  final bool isDaycare;
  final String offerName;
  final Widget? footer;
  final ValueChanged<String>? onDateSelected;
  final ValueChanged<int>? onSessionSelected;

  static String journalKind({required bool isDaycare}) {
    return isDaycare ? '本次安親回報' : '住宿照護紀錄';
  }

  static String pageTitle({required String shopName}) {
    return shopName.trim();
  }

  static const String emptySessionPhotosLabel = '本場尚無照護照片';
  static const String emptyBookingPhotosLabel = '尚未上傳照護照片';

  static const Map<String, String> _labels = <String, String>{
    'water': '飲水',
    'dryFood': '飼料',
    'wetFood': '罐頭',
    'snack': '零食',
    'stool': '大便',
    'urine': '尿尿',
    'wandToy': '逗貓棒',
    'scratchBoard': '貓抓板',
    'jumpPlatform': '貓跳台',
    'toyBall': '玩具球',
    'catHouse': '貓屋',
    'catnip': '貓薄荷',
    'silverVine': '木天蓼',
    'catGrass': '貓草',
  };

  static const List<String> _foodKeys = <String>[
    'water',
    'dryFood',
    'wetFood',
    'snack',
  ];

  static const List<String> _toiletKeys = <String>['stool', 'urine'];

  static const List<String> _activityKeys = <String>[
    'wandToy',
    'scratchBoard',
    'jumpPlatform',
    'toyBall',
    'catHouse',
  ];

  static const List<String> _relaxKeys = <String>[
    'catnip',
    'silverVine',
    'catGrass',
  ];

  static const Set<String> _shortValues = <String>{
    '無',
    '有',
    '少',
    '一般',
    '多',
    '正常',
    '偏少',
    '偏多',
    '異常',
  };

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String sessionName = sessionTabs.isEmpty
        ? setting.sessionLabel(selectedSessionIndex)
        : sessionTabs
              .firstWhere(
                (DailyCareJournalSessionTab tab) =>
                    tab.sessionIndex == selectedSessionIndex,
                orElse: () => sessionTabs.first,
              )
              .sessionName;

    if (const [
      'storybook',
      'forest',
      'magazine',
      'bento',
      'letter',
    ].contains(setting.journalTemplate)) {
      final values = record?.values ?? <String, dynamic>{};
      final groups = <String, List<DailyCareReferenceValue>>{};
      for (final entry in <String, (List<String>, String)>{
        'toilet': (_toiletKeys, 'toilet'),
        'food': (_foodKeys, 'food'),
        'activity': (_activityKeys, 'activity'),
        'relax': (_relaxKeys, 'relax'),
        'other': (const [], 'other'),
      }.entries) {
        final items = _itemsFor(
          values: values,
          builtInKeys: entry.value.$1,
          category: entry.value.$2,
        );
        if (items.isNotEmpty) {
          groups[entry.key] = [
            for (final item in items)
              DailyCareReferenceValue(
                item.label,
                item.value,
                longText: item.longText,
                fieldKey: item.fieldKey,
              ),
          ];
        }
      }
      groups['environment'] = [
        DailyCareReferenceValue(
          '溫度',
          _stringValue(values['temperature']).isEmpty
              ? '—'
              : '${_cleanNumber(values['temperature'])}°C',
          fieldKey: 'temperature',
        ),
        DailyCareReferenceValue(
          '濕度',
          _stringValue(values['humidity']).isEmpty
              ? '—'
              : '${_cleanNumber(values['humidity'])}%',
          fieldKey: 'humidity',
        ),
      ];
      if (_fieldEnabled('generalNote')) {
        groups['generalNote'] = [
          DailyCareReferenceValue(
            '',
            _stringValue(values['generalNote']).isEmpty
                ? '無'
                : _stringValue(values['generalNote']),
            longText: true,
            fieldKey: 'generalNote',
          ),
        ];
      }
      final photoOn =
          record != null &&
          showPhotoSection &&
          setting.journalDisplay.showPhotoSection;
      final selectedPhotos = photoOn
          ? (photosBoundToSelectedRecord
                ? photos
                : DailyCarePhotoMatch.recordPhotos(
                    photos: photos,
                    dailyCareRecordId: record?.id ?? '',
                    dateKey: selectedDateKey,
                    sessionIndex: selectedSessionIndex,
                  ))
          : const <DailyCarePhotoModel>[];
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: DailyCareReferenceReport(
            setting: setting,
            stableLayout: record?.values['_templateLayoutVersion'] == 2,
            editFieldBuilder: editFieldBuilder,
            editPhotoBuilder: editPhotoBuilder,
            stay: stay,
            shopName: shopName,
            isDaycare: isDaycare,
            locationName: isDaycare && offerName.isNotEmpty
                ? offerName
                : stay.roomName.isEmpty
                ? fallbackRoomName
                : stay.roomName,
            groups: record == null ? {} : groups,
            photos: selectedPhotos,
            composition: DailyCarePhotoComposition.decode(
              record?.values[DailyCarePhotoComposition.key],
            ),
            sessionName: sessionName,
            dateLabel: selectedDateKey,
            timeLabel: record?.updatedAt == null
                ? '—'
                : _timeText(record!.updatedAt!),
            filled: record != null,
            photosLoading: photoOn && photosLoading,
            photosError: photoOn ? photosError : '',
            extra: record == null
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('本場回報尚未完成，完成後會顯示實際照護內容與照片。'),
                  )
                : Column(
                    children: [
                      if (record!.petReports.isEmpty) _reporterLabel(record!.publicReporterName),
                      for (final report
                          in record!.petReports.values.whereType<Map>())
                        _publishedPetReportContext(report),
                    ],
                  ),
            footer: footer,
            navigation: Column(
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final date in dateKeys)
                      _referenceControl(
                        _referenceDateLabel(date),
                        date == selectedDateKey,
                        onDateSelected == null
                            ? null
                            : () => onDateSelected!(date),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final tab in sessionTabs)
                      _referenceControl(
                        tab.sessionName,
                        tab.sessionIndex == selectedSessionIndex,
                        onSessionSelected == null
                            ? null
                            : () => onSessionSelected!(tab.sessionIndex),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool showDates = dateKeys.length > 1;
    final bool showSessions = sessionTabs.length > 1;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: DailyCareJournalThemeTokens.contentMaxWidth,
        ),
        child: Column(
          children: <Widget>[
            _buildKindSubtitle(),
            if (record != null && record!.petReports.isEmpty)
              _reporterLabel(record!.publicReporterName),
            Expanded(
              child: CustomScrollView(
                slivers: <Widget>[
                  if (setting.journalTemplate.isNotEmpty)
                    SliverToBoxAdapter(
                      child: DailyCareTemplateBanner(
                        setting: setting,
                        petNames: stay.petNamesText,
                      ),
                    ),
                  if (showDates || showSessions)
                    SliverToBoxAdapter(
                      child: _buildDateSessionSwitcher(
                        colors: colors,
                        showDates: showDates,
                        showSessions: showSessions,
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: _buildHeroSummary(
                        colors: colors,
                        sessionName: sessionName,
                        filled: record != null,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(<Widget>[
                        if (record == null)
                          _EmptySessionView(setting: setting)
                        else
                          _buildRecordBody(colors: colors, record: record!),
                        if (footer != null) ...<Widget>[
                          const SizedBox(height: 16),
                          footer!,
                        ],
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _referenceControl(String label, bool selected, VoidCallback? onTap) {
    final tint = Color(
      setting.journalHeader.inkColorArgb == 0
          ? 0xFF62442E
          : setting.journalHeader.inkColorArgb,
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? tint : Colors.white.withValues(alpha: .65),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: tint.withValues(alpha: .25)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : tint,
          ),
        ),
      ),
    );
  }

  String _referenceDateLabel(String date) {
    final parsed = _parseDateKey(date);
    return parsed == null
        ? date
        : '${parsed.month}/${parsed.day} ${_weekdayShort(parsed)}';
  }

  Color get _headerFill {
    return const Color(0xFFFFFDFB);
  }

  Color _headerInk(ColorScheme colors) {
    return DailyCareInk.headerOf(
      header: setting.journalHeader,
      fill: _headerFill,
      colors: colors,
    );
  }

  Widget _headerSurface({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(10, 8, 10, 8),
  }) {
    if (setting.journalHeader.useCardBackground) {
      return DailyCareCardSurface(
        setting: setting,
        layout: setting.journalHeader.asInkLayout,
        padding: padding,
        child: child,
      );
    }
    return _JournalCard(
      setting: setting,
      padding: padding,
      fill: _headerFill,
      child: child,
    );
  }

  Widget _buildDateSessionSwitcher({
    required ColorScheme colors,
    required bool showDates,
    required bool showSessions,
  }) {
    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (showDates) _buildDateSelector(colors: colors),
            if (showDates && showSessions) const SizedBox(height: 8),
            if (showSessions) _buildSessionSelector(colors: colors),
          ],
        ),
      ),
    );
  }

  Widget _buildKindSubtitle() {
    final String shop = shopName.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(
        children: <Widget>[
          if (showShopHeading && shop.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                shop,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: DailyCareJournalThemeTokens.headerInk,
                  height: 1.2,
                ),
              ),
            ),
          Text(
            journalKind(isDaycare: isDaycare),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DailyCareJournalThemeTokens.primary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSummary({
    required ColorScheme colors,
    required String sessionName,
    required bool filled,
  }) {
    final DateTime? date = _parseDateKey(selectedDateKey);
    final String viewingDate = date == null
        ? selectedDateKey
        : '${date.month}/${date.day}';
    final String roomName = stay.roomName.trim().isEmpty
        ? fallbackRoomName.trim()
        : stay.roomName.trim();
    final String roomOrOffer = isDaycare
        ? (offerName.trim().isNotEmpty
              ? offerName.trim()
              : (roomName.isEmpty ? '安親方案' : roomName))
        : (roomName.isEmpty ? '尚未分房' : roomName);
    final String fillTime = record?.updatedAt == null
        ? '尚未更新'
        : '填寫 ${_timeText(record!.updatedAt!)}';

    final bool showLogo = setting.logoVisible && shopLogoUrl.trim().isNotEmpty;
    final Color ink = _headerInk(colors);
    final Widget details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _heroLine(
          icon: isDaycare ? Icons.spa_outlined : Icons.meeting_room_outlined,
          label: isDaycare ? '方案／房間' : '房間',
          value: roomOrOffer,
          ink: ink,
        ),
        _heroLine(
          icon: Icons.pets_outlined,
          label: isDaycare ? '安親寵物' : '入住寵物',
          value: stay.petNamesText,
          maxLines: 2,
          ink: ink,
        ),
        if (stay.stayDateText.isNotEmpty)
          _heroLine(
            icon: Icons.calendar_month_outlined,
            label: isDaycare ? '服務日期' : '住宿日期',
            value: stay.stayDateText,
            ink: ink,
          ),
        _heroLine(
          icon: Icons.visibility_outlined,
          label: '目前查看',
          value: '$viewingDate · $sessionName',
          ink: ink,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.schedule_outlined,
                size: 14,
                color: ink.withValues(alpha: 0.72),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  fillTime,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    color: ink.withValues(alpha: 0.72),
                  ),
                ),
              ),
              _FilledChip(filled: filled, ink: ink),
            ],
          ),
        ),
      ],
    );
    return KeyedSubtree(
      key: const ValueKey<String>('journal-header-hero'),
      child: _headerSurface(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: showLogo
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _heroLogo(),
                  const SizedBox(width: 8),
                  Expanded(child: details),
                ],
              )
            : details,
      ),
    );
  }

  Widget _heroLogo() {
    return ClipOval(
      child: Image.network(
        shopLogoUrl,
        width: 30,
        height: 30,
        fit: BoxFit.cover,
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return const SizedBox.shrink();
            },
      ),
    );
  }

  Widget _heroLine({
    required IconData icon,
    required String label,
    required String value,
    required Color ink,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 14, color: ink.withValues(alpha: 0.72)),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                color: ink.withValues(alpha: 0.72),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector({required ColorScheme colors}) {
    return Builder(
      builder: (BuildContext context) {
        final Color ink = _headerInk(colors);
        final double textScale = MediaQuery.textScalerOf(context).scale(1);
        return KeyedSubtree(
          key: const ValueKey<String>('journal-header-dates'),
          child: _headerSurface(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: SizedBox(
              height: 56 * textScale,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: dateKeys.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) {
                  final String dateKey = dateKeys[index];
                  final bool selected = dateKey == selectedDateKey;
                  final DateTime? date = _parseDateKey(dateKey);

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: onDateSelected == null
                          ? null
                          : () => onDateSelected!(dateKey),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 62,
                        decoration: BoxDecoration(
                          color: selected
                              ? DailyCareJournalThemeTokens.primary
                              : ink.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? DailyCareJournalThemeTokens.primary
                                : ink.withValues(alpha: 0.22),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                date == null
                                    ? dateKey
                                    : '${date.month}/${date.day}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                date == null ? '' : _weekdayShort(date),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: selected
                                      ? Colors.white.withValues(alpha: 0.86)
                                      : ink.withValues(alpha: 0.62),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSessionSelector({required ColorScheme colors}) {
    return Builder(
      builder: (BuildContext context) {
        return KeyedSubtree(
          key: const ValueKey<String>('journal-header-sessions'),
          child: _headerSurface(
            padding: const EdgeInsets.all(4),
            child: SizedBox(
              height: 36 * MediaQuery.textScalerOf(context).scale(1),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: sessionTabs.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: 6),
                itemBuilder: (BuildContext context, int index) {
                  final DailyCareJournalSessionTab tab = sessionTabs[index];
                  final bool selected =
                      tab.sessionIndex == selectedSessionIndex;
                  return _sessionChip(
                    colors: colors,
                    tab: tab,
                    selected: selected,
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sessionChip({
    required ColorScheme colors,
    required DailyCareJournalSessionTab tab,
    required bool selected,
  }) {
    final Color ink = _headerInk(colors);
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onSessionSelected == null
          ? null
          : () => onSessionSelected!(tab.sessionIndex),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? DailyCareJournalThemeTokens.primary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              _sessionIcon(tab.sessionIndex, tab.sessionName),
              size: 16,
              color: selected ? Colors.white : ink.withValues(alpha: 0.55),
            ),
            const SizedBox(width: 6),
            Text(
              tab.sessionName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordBody({
    required ColorScheme colors,
    required DailyCareRecordModel record,
  }) {
    final Map<String, dynamic> values = record.values;
    final List<_CareItem> foodItems = _itemsFor(
      values: values,
      builtInKeys: _foodKeys,
      category: 'food',
    );
    final List<_CareItem> toiletItems = _itemsFor(
      values: values,
      builtInKeys: _toiletKeys,
      category: 'toilet',
    );
    final List<_CareItem> activityItems = _itemsFor(
      values: values,
      builtInKeys: _activityKeys,
      category: 'activity',
    );
    final List<_CareItem> relaxItems = _itemsFor(
      values: values,
      builtInKeys: _relaxKeys,
      category: 'relax',
    );
    final List<_CareItem> otherItems = _itemsFor(
      values: values,
      builtInKeys: const <String>[],
      category: 'other',
    );
    final String generalNote = _stringValue(values['generalNote']);
    final Map<String, DailyCareJournalCardLayout> layouts =
        setting.resolvedJournalCards;
    final bool photoOn =
        showPhotoSection && setting.journalDisplay.showPhotoSection;
    final List<DailyCarePhotoModel> sessionPhotos = photosBoundToSelectedRecord
        ? photos
        : DailyCarePhotoMatch.recordPhotos(
            photos: photos,
            dailyCareRecordId: record.id,
            dateKey: selectedDateKey,
            sessionIndex: selectedSessionIndex,
          );

    final Map<String, _LaidCard> built = <String, _LaidCard>{};
    final Widget env = _buildEnvironmentCard(values: values);
    built[DailyCareJournalCardKeys.environment] = _LaidCard(
      layout: layouts[DailyCareJournalCardKeys.environment]!,
      forceFull: false,
      minHalfWidth: 120,
      child: env,
    );
    built[DailyCareJournalCardKeys.toilet] = _LaidCard(
      layout: layouts[DailyCareJournalCardKeys.toilet]!,
      forceFull: false,
      minHalfWidth: 120,
      child: _ToiletStatusCard(
        setting: setting,
        items: toiletItems,
        layout: layouts[DailyCareJournalCardKeys.toilet]!,
      ),
    );
    if (foodItems.isNotEmpty) {
      built[DailyCareJournalCardKeys.food] = _LaidCard(
        layout: layouts[DailyCareJournalCardKeys.food]!,
        forceFull: foodItems.any((_CareItem item) => item.longText),
        child: _CategoryCard(
          setting: setting,
          title: '生活狀況',
          layout: layouts[DailyCareJournalCardKeys.food]!,
          items: foodItems,
        ),
      );
    }
    if (activityItems.isNotEmpty) {
      built[DailyCareJournalCardKeys.activity] = _LaidCard(
        layout: layouts[DailyCareJournalCardKeys.activity]!,
        forceFull: activityItems.any((_CareItem item) => item.longText),
        child: _CategoryCard(
          setting: setting,
          title: '活動與玩樂',
          layout: layouts[DailyCareJournalCardKeys.activity]!,
          items: activityItems,
        ),
      );
    }
    if (relaxItems.isNotEmpty) {
      built[DailyCareJournalCardKeys.relax] = _LaidCard(
        layout: layouts[DailyCareJournalCardKeys.relax]!,
        forceFull: relaxItems.any((_CareItem item) => item.longText),
        child: _CategoryCard(
          setting: setting,
          title: '放鬆與用品',
          layout: layouts[DailyCareJournalCardKeys.relax]!,
          items: relaxItems,
        ),
      );
    }
    final DailyCareJournalCardLayout noteLayout =
        layouts[DailyCareJournalCardKeys.generalNote]!;
    if (_fieldEnabled('generalNote') && noteLayout.visible) {
      built[DailyCareJournalCardKeys.generalNote] = _LaidCard(
        layout: noteLayout,
        forceFull: true,
        child: _GeneralNoteCard(
          setting: setting,
          note: generalNote.isEmpty ? '無' : generalNote,
          layout: noteLayout,
        ),
      );
    }
    if (photoOn &&
        (setting.journalTemplate.isEmpty ||
            sessionPhotos.isNotEmpty ||
            photosLoading ||
            photosError.isNotEmpty)) {
      built[DailyCareJournalCardKeys.photos] = _LaidCard(
        layout: layouts[DailyCareJournalCardKeys.photos]!,
        forceFull: true,
        child: _SessionPhotoCard(
          composition: DailyCarePhotoComposition.decode(
            record.values[DailyCarePhotoComposition.key],
          ),
          setting: setting,
          layout: layouts[DailyCareJournalCardKeys.photos]!,
          photos: sessionPhotos,
          photosLoading: photosLoading,
          photosError: photosError,
          bookingHasPhotos: photos.isNotEmpty,
        ),
      );
    }
    if (otherItems.isNotEmpty) {
      built['other'] = _LaidCard(
        layout: const DailyCareJournalCardLayout(key: 'other', order: 99),
        forceFull: true,
        child: _CategoryCard(
          setting: setting,
          title: '其他紀錄',
          layout: const DailyCareJournalCardLayout(key: 'other', order: 99),
          items: otherItems,
        ),
      );
    }

    if (setting.journalTemplate.isNotEmpty) {
      final groups = <String, (String, List<_CareItem>)>{
        'environment': (
          '環境狀況',
          [
            _CareItem(
              label: '溫度',
              value: _stringValue(values['temperature']).isEmpty
                  ? '尚未填寫'
                  : '${_cleanNumber(values['temperature'])}°C',
              longText: false,
            ),
            _CareItem(
              label: '濕度',
              value: _stringValue(values['humidity']).isEmpty
                  ? '尚未填寫'
                  : '${_cleanNumber(values['humidity'])}%',
              longText: false,
            ),
          ],
        ),
        'toilet': ('大小便狀況', toiletItems),
        'food': ('飲食飲水', foodItems),
        'activity': ('活動與玩樂', activityItems),
        'relax': ('放鬆與用品', relaxItems),
        'other': ('其他紀錄', otherItems),
        'generalNote': (
          '管家小記',
          [
            _CareItem(
              label: '',
              value: generalNote.isEmpty ? '無' : generalNote,
              longText: true,
            ),
          ],
        ),
      };
      for (final entry in groups.entries) {
        final previous = built[entry.key];
        if (previous == null) continue;
        built[entry.key] = _LaidCard(
          layout: previous.layout,
          forceFull: previous.forceFull,
          child: _TemplateValueCard(
            setting: setting,
            layout: previous.layout,
            title: entry.value.$1,
            items: entry.value.$2,
          ),
        );
      }
    }

    final List<_LaidCard> ordered =
        DailyCareJournalCardLayout.displaySorted(layouts)
            .where((DailyCareJournalCardLayout item) {
              if (!built.containsKey(item.key)) {
                return false;
              }
              if (item.key == DailyCareJournalCardKeys.environment ||
                  item.key == DailyCareJournalCardKeys.toilet) {
                return true;
              }
              return item.visible;
            })
            .map((DailyCareJournalCardLayout item) => built[item.key]!)
            .toList();
    if (built.containsKey('other')) {
      ordered.add(built['other']!);
    }

    if (setting.journalTemplate.isNotEmpty) {
      final style = setting.journalTemplate;
      final photoCard = built[DailyCareJournalCardKeys.photos];
      final topPhoto =
          const ['storybook', 'forest', 'magazine'].contains(style) &&
          sessionPhotos.isNotEmpty &&
          layouts[DailyCareJournalCardKeys.photos]!.visible;
      final cards = ordered
          .where(
            (card) =>
                !topPhoto || card.layout.key != DailyCareJournalCardKeys.photos,
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final report in record.petReports.values.whereType<Map>())
            _publishedPetReportContext(report),
          if (topPhoto && photoCard != null) ...[
            photoCard.child,
            SizedBox(height: setting.cardGap),
          ],
          LayoutBuilder(
            builder: (context, c) {
              final rows = <Widget>[];
              for (var i = 0; i < cards.length; i++) {
                final card = cards[i];
                final pair =
                    const ['storybook', 'bento', 'magazine'].contains(style) &&
                    card.layout.isHalf &&
                    !card.forceFull &&
                    c.maxWidth >= 310 &&
                    i + 1 < cards.length &&
                    cards[i + 1].layout.isHalf &&
                    !cards[i + 1].forceFull;
                if (rows.isNotEmpty) {
                  rows.add(SizedBox(height: setting.cardGap));
                }
                if (pair) {
                  rows.add(
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: card.child),
                        SizedBox(width: setting.cardGap),
                        Expanded(child: cards[++i].child),
                      ],
                    ),
                  );
                } else {
                  rows.add(
                    DailyCareTemplateSection(
                      style: style,
                      index: i,
                      child: card.child,
                    ),
                  );
                }
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              );
            },
          ),
        ],
      );
    }

    final List<_LaidCard> rest = ordered
        .where((_LaidCard card) => !card.layout.isPinned)
        .toList();
    final _LaidCard? envCard = built[DailyCareJournalCardKeys.environment];
    final _LaidCard? toiletCard = built[DailyCareJournalCardKeys.toilet];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxW = constraints.maxWidth;
        final double gap = setting.cardGap;
        final double halfW = (maxW - gap) / 2;
        final bool canHalf =
            maxW >= DailyCareJournalThemeTokens.minHalfPairWidth &&
            halfW >= 148;
        final List<Widget> rows = <Widget>[
          for (final report in record.petReports.values.whereType<Map>())
            _publishedPetReport(context, report),
        ];
        if (envCard != null && toiletCard != null) {
          rows.add(
            IntrinsicHeight(
              key: const ValueKey<String>('daily-care-pinned-row'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: envCard.child),
                  SizedBox(width: gap),
                  Expanded(child: toiletCard.child),
                ],
              ),
            ),
          );
        }
        int index = 0;
        while (index < rest.length) {
          final _LaidCard current = rest[index];
          final bool currentHalf =
              canHalf &&
              current.layout.isHalf &&
              !current.forceFull &&
              halfW >= current.minHalfWidth;
          if (currentHalf && index + 1 < rest.length) {
            final _LaidCard next = rest[index + 1];
            final bool nextHalf =
                next.layout.isHalf &&
                !next.forceFull &&
                halfW >= next.minHalfWidth;
            if (nextHalf) {
              if (rows.isNotEmpty) {
                rows.add(SizedBox(height: gap));
              }
              rows.add(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: current.child),
                    SizedBox(width: gap),
                    Expanded(child: next.child),
                  ],
                ),
              );
              index += 2;
              continue;
            }
          }
          if (rows.isNotEmpty) {
            rows.add(SizedBox(height: gap));
          }
          rows.add(current.child);
          index += 1;
        }
        return Column(children: rows);
      },
    );
  }

  Widget _reporterLabel(String name) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text('回報人員：${name.isEmpty ? '未記錄' : name}'),
  );

  Widget _publishedPetReportContext(Map report) =>
      Builder(builder: (context) => _publishedPetReport(context, report));

  Widget _publishedPetReport(BuildContext context, Map report) {
    const labels = {
      'appetite': '飲食',
      'stool': '排便',
      'urine': '排尿',
      'mood': '精神',
      'note': '照護備註',
    };
    final values = report['values'];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              '${report['name'] ?? '貓咪'}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            _reporterLabel((report['reporterName'] ?? '').toString().trim()),
            if (values is Map)
              for (final label in labels.entries)
                if (values[label.key] is String &&
                    (values[label.key] as String).isNotEmpty)
                  Text('${label.value}　${values[label.key]}'),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentCard({required Map<String, dynamic> values}) {
    final DailyCareJournalCardLayout? layout =
        setting.resolvedJournalCards[DailyCareJournalCardKeys.environment];
    final dynamic temperature = values['temperature'];
    final dynamic humidity = values['humidity'];
    final String temperatureText = _stringValue(temperature);
    final String humidityText = _stringValue(humidity);

    return DailyCareIllustratedShell(
      key: const ValueKey<String>('journal-card-environment'),
      setting: setting,
      layout:
          layout ??
          const DailyCareJournalCardLayout(
            key: DailyCareJournalCardKeys.environment,
          ),
      title: '環境狀況',
      fill: DailyCareJournalThemeTokens.fillOf(
        layout?.colorKey ?? DailyCareJournalCardStyle.colorMint,
      ),
      child: _EnvironmentMetrics(
        layout:
            layout ??
            const DailyCareJournalCardLayout(
              key: DailyCareJournalCardKeys.environment,
            ),
        fill: DailyCareJournalThemeTokens.fillOf(
          layout?.colorKey ?? DailyCareJournalCardStyle.colorMint,
        ),
        temperatureLabel: temperatureText.isEmpty
            ? '尚未填寫'
            : '${_cleanNumber(temperature)}°C',
        humidityLabel: humidityText.isEmpty
            ? '尚未填寫'
            : '${_cleanNumber(humidity)}%',
        emptyTemperature: temperatureText.isEmpty,
        emptyHumidity: humidityText.isEmpty,
      ),
    );
  }

  List<_CareItem> _itemsFor({
    required Map<String, dynamic> values,
    required List<String> builtInKeys,
    required String category,
  }) {
    final List<_CareItem> items = <_CareItem>[];

    for (final String key in builtInKeys) {
      if (!_fieldEnabled(key)) {
        continue;
      }

      final String value = _stringValue(values[key]);
      if (value.isEmpty &&
          !DailyCareReportFormat.isAlwaysOn(key) &&
          editFieldBuilder == null &&
          values['_templateLayoutVersion'] != 2) {
        continue;
      }

      items.add(
        _CareItem(
          fieldKey: key,
          label: _labels[key] ?? key,
          value: value.isEmpty ? '尚未填寫' : value,
          longText: value.isNotEmpty && !_shortValues.contains(value),
        ),
      );
    }

    for (final DailyCareCustomField field in setting.customFields) {
      if (field.category != category) {
        continue;
      }

      final String value = _stringValue(values[field.id]);
      if (value.isEmpty &&
          editFieldBuilder == null &&
          values['_templateLayoutVersion'] != 2) {
        continue;
      }

      items.add(
        _CareItem(
          fieldKey: field.id,
          label: field.label,
          value: value.isEmpty ? '尚未填寫' : value,
          longText: field.inputType == 'text' || !_shortValues.contains(value),
        ),
      );
    }

    return items;
  }

  bool _fieldEnabled(String key) {
    return setting.isCareFieldEnabled(key);
  }

  String _stringValue(Object? value) {
    if (value == null) {
      return '';
    }
    try {
      return value.toString().trim();
    } catch (_) {
      return '';
    }
  }

  IconData _sessionIcon(int sessionIndex, String sessionName) {
    if (sessionName.contains('晚上') || sessionName.contains('晚間')) {
      return Icons.nightlight_outlined;
    }
    if (sessionName.contains('下午')) {
      return Icons.light_mode_outlined;
    }
    if (sessionName.contains('上午')) {
      return Icons.wb_sunny_outlined;
    }
    if (sessionIndex <= 0) {
      return Icons.wb_sunny_outlined;
    }
    if (sessionIndex == 1) {
      return Icons.light_mode_outlined;
    }
    return Icons.nightlight_outlined;
  }

  String _cleanNumber(dynamic value) {
    if (value is num) {
      if (value % 1 == 0) {
        return value.toInt().toString();
      }
      return value.toString();
    }
    try {
      return value.toString();
    } catch (_) {
      return '';
    }
  }

  String _timeText(DateTime value) {
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  String _weekdayShort(DateTime value) {
    const List<String> labels = <String>['一', '二', '三', '四', '五', '六', '日'];
    return labels[value.weekday - 1];
  }

  DateTime? _parseDateKey(String value) {
    final List<String> parts = value.split('/');
    if (parts.length != 3) {
      return null;
    }

    final int? year = int.tryParse(parts[0]);
    final int? month = int.tryParse(parts[1]);
    final int? day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }

    return DateTime(year, month, day);
  }
}

class _TemplateValueCard extends StatelessWidget {
  const _TemplateValueCard({
    required this.setting,
    required this.layout,
    required this.title,
    required this.items,
  });
  final DailyCareSettingModel setting;
  final DailyCareJournalCardLayout layout;
  final String title;
  final List<_CareItem> items;
  @override
  Widget build(BuildContext context) {
    final fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    final accent = Color(
      setting.journalHeader.inkColorArgb == 0
          ? 0xFF5B4937
          : setting.journalHeader.inkColorArgb,
    );
    final soft =
        setting.journalTemplate == 'storybook' ||
        setting.journalTemplate == 'bento';
    return DailyCareCardSurface(
      setting: setting,
      layout: layout,
      fill: fill,
      padding: EdgeInsets.all(setting.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: soft ? 8 : 0,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: soft
                    ? Colors.white.withValues(alpha: .75)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DailyCareTitleIcon(layout: layout, color: accent),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in items)
                  if (item.longText)
                    SizedBox(
                      width: c.maxWidth,
                      child: Text(
                        '${item.label.isEmpty ? '' : '${item.label}：'}${item.value}',
                        style: TextStyle(
                          color: ink,
                          fontSize: 14,
                          height: 1.65,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            item.label,
                            style: TextStyle(
                              color: ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  DailyCareConditionTone.fillFor(item.value) ??
                                  (item.value == '無'
                                      ? const Color(0xFFE7E5E1)
                                      : accent.withValues(alpha: .10)),
                              borderRadius: BorderRadius.circular(
                                setting.journalTemplate == 'magazine' ? 3 : 14,
                              ),
                            ),
                            child: DailyCareConditionText(
                              item.value,
                              style: TextStyle(
                                color: ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LaidCard {
  const _LaidCard({
    required this.layout,
    required this.child,
    this.forceFull = false,
    this.minHalfWidth = 148,
  });

  final DailyCareJournalCardLayout layout;
  final Widget child;
  final bool forceFull;
  final double minHalfWidth;
}

class _CareItem {
  const _CareItem({
    this.fieldKey = '',
    required this.label,
    required this.value,
    required this.longText,
  });

  final String label;
  final String fieldKey;
  final String value;
  final bool longText;
}

class _EnvironmentMetrics extends StatelessWidget {
  const _EnvironmentMetrics({
    required this.layout,
    required this.fill,
    required this.temperatureLabel,
    required this.humidityLabel,
    required this.emptyTemperature,
    required this.emptyHumidity,
  });

  final DailyCareJournalCardLayout layout;
  final Color fill;
  final String temperatureLabel;
  final String humidityLabel;
  final bool emptyTemperature;
  final bool emptyHumidity;

  @override
  Widget build(BuildContext context) {
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _metricColumn(
            asset: DailyCareIllustrations.environment,
            label: '溫度',
            value: temperatureLabel,
            empty: emptyTemperature,
            ink: ink,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 22),
          child: SizedBox(
            height: 36,
            child: VerticalDivider(
              width: 16,
              thickness: 1,
              color: ink.withValues(alpha: 0.18),
            ),
          ),
        ),
        Expanded(
          child: _metricColumn(
            asset: DailyCareIllustrations.humidity,
            label: '濕度',
            value: humidityLabel,
            empty: emptyHumidity,
            ink: ink,
          ),
        ),
      ],
    );
  }

  Widget _metricColumn({
    required String asset,
    required String label,
    required String value,
    required bool empty,
    required Color ink,
  }) {
    return Column(
      children: <Widget>[
        DailyCareSvgIcon(asset: asset, color: ink, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: ink.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              key: ValueKey<String>('journal-metric-$label'),
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: empty ? 13 : 22,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToiletStatusCard extends StatelessWidget {
  const _ToiletStatusCard({
    required this.setting,
    required this.items,
    required this.layout,
  });

  final DailyCareSettingModel setting;
  final List<_CareItem> items;
  final DailyCareJournalCardLayout layout;

  @override
  Widget build(BuildContext context) {
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    _CareItem stool = const _CareItem(label: '大便', value: '無', longText: false);
    _CareItem urine = const _CareItem(label: '尿尿', value: '無', longText: false);
    for (final _CareItem item in items) {
      if (item.label == '大便') {
        stool = item;
      }
      if (item.label == '尿尿') {
        urine = item;
      }
    }
    return DailyCareIllustratedShell(
      key: const ValueKey<String>('journal-card-toilet'),
      setting: setting,
      layout: layout,
      title: '大小便狀況',
      fill: fill,
      ink: ink,
      child: Row(
        key: const ValueKey<String>('journal-toilet-horizontal'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: _ToiletStatBlock(item: stool, ink: ink, fill: fill),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 36,
              child: VerticalDivider(
                width: 16,
                thickness: 1,
                color: ink.withValues(alpha: 0.18),
              ),
            ),
          ),
          Expanded(
            child: _ToiletStatBlock(item: urine, ink: ink, fill: fill),
          ),
        ],
      ),
    );
  }
}

class _ToiletStatBlock extends StatelessWidget {
  const _ToiletStatBlock({
    required this.item,
    required this.ink,
    required this.fill,
  });

  final _CareItem item;
  final Color ink;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final String value = item.value.trim().isEmpty || item.value == '尚未填寫'
        ? '無'
        : item.value;
    return Column(
      children: <Widget>[
        Text(
          item.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: ink.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color:
                DailyCareConditionTone.fillFor(value) ??
                DailyCareInk.chipFill(ink, fill),
            borderRadius: BorderRadius.circular(20),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DailyCareConditionText(
              value,
              style: TextStyle(
                fontSize: 14,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: _statusColor(Theme.of(context).colorScheme, value),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _JournalCard extends StatelessWidget {
  const _JournalCard({
    required this.child,
    this.setting,
    this.padding = const EdgeInsets.fromLTRB(12, 12, 12, 10),
    this.fill,
  });

  final Widget child;
  final DailyCareSettingModel? setting;
  final EdgeInsetsGeometry padding;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Widget body = fill == null && setting != null
        ? DailyCareCardSurface(
            setting: setting!,
            padding: padding,
            child: child,
          )
        : Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              color: fill ?? Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(setting?.cardRadius ?? 16),
              border: Border.all(color: colors.outline.withValues(alpha: 0.08)),
            ),
            child: child,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: body,
    );
  }
}

class _FilledChip extends StatelessWidget {
  const _FilledChip({required this.filled, required this.ink});

  final bool filled;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled
            ? DailyCareJournalThemeTokens.primary.withValues(alpha: 0.16)
            : DailyCareInk.chipFill(ink, const Color(0xFFFFFDFB)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        filled ? '✓ 已填寫' : '尚未填寫',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: filled ? DailyCareJournalThemeTokens.primary : ink,
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.setting,
    required this.title,
    required this.layout,
    required this.items,
  });

  final DailyCareSettingModel setting;
  final String title;
  final DailyCareJournalCardLayout layout;
  final List<_CareItem> items;

  @override
  Widget build(BuildContext context) {
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    final List<_CareItem> compactItems = items
        .where((_CareItem item) => !item.longText)
        .toList();
    final List<_CareItem> noteItems = items
        .where((_CareItem item) => item.longText)
        .toList();

    return DailyCareIllustratedShell(
      setting: setting,
      layout: layout,
      title: title,
      fill: fill,
      ink: ink,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double textScale = MediaQuery.textScalerOf(context).scale(1);
          final bool twoColumn =
              compactItems.length > 1 &&
              constraints.maxWidth >= 268 * textScale;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (twoColumn)
                ..._twoColumnRows(compactItems, ink, fill)
              else
                for (final _CareItem item in compactItems)
                  _CareItemRow(item: item, ink: ink, fill: fill),
              for (final _CareItem item in noteItems)
                _CareNoteRow(item: item, ink: ink, fill: fill),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _twoColumnRows(List<_CareItem> items, Color ink, Color fill) {
    final List<Widget> rows = <Widget>[];

    for (int index = 0; index < items.length; index += 2) {
      final _CareItem left = items[index];
      final _CareItem? right = index + 1 < items.length
          ? items[index + 1]
          : null;

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _CareItemRow(
                  item: left,
                  tight: true,
                  ink: ink,
                  fill: fill,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _CareItemRow(
                        item: right,
                        tight: true,
                        ink: ink,
                        fill: fill,
                      ),
              ),
            ],
          ),
        ),
      );
    }

    return rows;
  }
}

class _CareItemRow extends StatelessWidget {
  const _CareItemRow({
    required this.item,
    this.tight = false,
    required this.ink,
    required this.fill,
  });

  final _CareItem item;
  final bool tight;
  final Color ink;
  final Color fill;

  static double _lineWidth(String text, TextStyle style, TextScaler scaler) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final Color tone =
        DailyCareConditionTone.colorFor(item.value) ??
        Color.alphaBlend(
          _statusColor(
            Theme.of(context).colorScheme,
            item.value,
          ).withValues(alpha: ink.computeLuminance() > 0.62 ? 0.35 : 0.0),
          ink,
        );
    final TextStyle nameStyle = TextStyle(
      fontSize: 13,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: ink.withValues(alpha: 0.82),
    );
    final TextStyle valueStyle = TextStyle(
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: tone,
    );
    final Widget chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color:
            DailyCareConditionTone.fillFor(item.value) ??
            DailyCareInk.chipFill(ink, fill),
        borderRadius: BorderRadius.circular(20),
      ),
      child: DailyCareConditionText(item.value, style: valueStyle),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: tight ? 4 : 6),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          final double nameWidth = _lineWidth(item.label, nameStyle, scaler);
          final double chipWidth =
              _lineWidth(item.value, valueStyle, scaler) + 14;
          final bool stackVertically =
              constraints.maxWidth < nameWidth + 8 + chipWidth;
          final Widget name = Text(item.label, style: nameStyle);
          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[name, const SizedBox(height: 4), chip],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: name),
              const SizedBox(width: 6),
              chip,
            ],
          );
        },
      ),
    );
  }
}

class _CareNoteRow extends StatelessWidget {
  const _CareNoteRow({
    required this.item,
    required this.ink,
    required this.fill,
  });

  final _CareItem item;
  final Color ink;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: DailyCareInk.chipFill(ink, fill).withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            item.label.isEmpty ? '照護員紀錄' : item.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ink.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            style: TextStyle(fontSize: 13, height: 1.5, color: ink),
          ),
        ],
      ),
    );
  }
}

class _GeneralNoteCard extends StatelessWidget {
  const _GeneralNoteCard({
    required this.setting,
    required this.note,
    required this.layout,
  });

  final DailyCareSettingModel setting;
  final String note;
  final DailyCareJournalCardLayout layout;

  @override
  Widget build(BuildContext context) {
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    return DailyCareIllustratedShell(
      key: const ValueKey<String>('journal-card-general-note'),
      setting: setting,
      layout: layout,
      title: '今日概況',
      fill: fill,
      ink: ink,
      longText: true,
      child: Text(
        note,
        style: TextStyle(fontSize: 13, height: 1.55, color: ink),
      ),
    );
  }
}

class _SessionPhotoCard extends StatelessWidget {
  const _SessionPhotoCard({
    required this.setting,
    this.composition = const DailyCarePhotoComposition(),
    required this.layout,
    required this.photos,
    required this.photosLoading,
    this.photosError = '',
    required this.bookingHasPhotos,
  });

  final DailyCareSettingModel setting;
  final DailyCarePhotoComposition composition;
  final DailyCareJournalCardLayout layout;
  final List<DailyCarePhotoModel> photos;
  final bool photosLoading;
  final String photosError;
  final bool bookingHasPhotos;

  @override
  Widget build(BuildContext context) {
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    Widget body;
    if (photosError.trim().isNotEmpty) {
      body = Text(
        photosError.trim(),
        style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.7)),
      );
    } else if (photosLoading) {
      body = Text(
        '載入照護照片…',
        style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.7)),
      );
    } else if (photos.isEmpty) {
      body = Text(
        bookingHasPhotos
            ? DailyCareJournalRenderer.emptySessionPhotosLabel
            : DailyCareJournalRenderer.emptyBookingPhotosLabel,
        style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.7)),
      );
    } else if (photos.every(
      (DailyCarePhotoModel photo) => photo.retentionEnded,
    )) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '照片保存期限已結束',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '照護紀錄仍會保留，照片已依保存期限自動清除。',
            style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.7)),
          ),
        ],
      );
    } else {
      body = DailyCarePhotoGallery(
        photos: photos,
        composition: composition,
        style: setting.journalTemplate,
        radius: setting.photoRadius,
      );
    }
    return DailyCareIllustratedShell(
      setting: setting,
      layout: layout,
      title: '照護照片',
      fill: fill,
      ink: ink,
      child: body,
    );
  }
}

class _EmptySessionView extends StatelessWidget {
  const _EmptySessionView({required this.setting});

  final DailyCareSettingModel setting;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return _JournalCard(
      setting: setting,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.menu_book_outlined,
              size: 34,
              color: colors.onSurface.withValues(alpha: 0.28),
            ),
            const SizedBox(height: 10),
            const Text(
              '這個時段尚未有照護紀錄',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '店家完成本場照護後，內容會顯示在這裡。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _statusColor(ColorScheme colors, String value) {
  final semantic = DailyCareConditionTone.colorFor(value);
  if (semantic != null) return semantic;
  switch (value) {
    case '有':
    case '正常':
    case '一般':
      return colors.primary;
    case '多':
    case '偏多':
      return colors.tertiary;
    case '少':
    case '偏少':
      return colors.secondary;
    case '異常':
      return colors.error;
    case '無':
    default:
      return colors.onSurface.withValues(alpha: 0.48);
  }
}
