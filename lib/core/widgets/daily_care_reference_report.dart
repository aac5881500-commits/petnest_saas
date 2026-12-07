import '../models/daily_care_photo_composition.dart';
import '../models/daily_care_condition_tone.dart';
import 'daily_care_condition_text.dart';
import 'package:flutter/material.dart';
import '../models/daily_care_setting_model.dart';
import '../models/daily_care_photo_model.dart';
import '../models/daily_care_stay_info.dart';
import '../models/daily_care_journal_layout.dart';
import 'daily_care_photo_gallery.dart';
import 'daily_care_illustrations.dart';
import 'daily_care_field_icon.dart';
import 'daily_care_report_frame.dart';

class DailyCareReferenceValue {
  const DailyCareReferenceValue(
    this.label,
    this.value, {
    this.longText = false,
    this.fieldKey = '',
  });
  final String label, value;
  final String fieldKey;
  final bool longText;
}

/// Five independent reference compositions. Text, controls and photos stay live.
class DailyCareReferenceReport extends StatelessWidget {
  const DailyCareReferenceReport({
    super.key,
    required this.setting,
    required this.stay,
    required this.shopName,
    required this.navigation,
    required this.groups,
    required this.photos,
    required this.sessionName,
    required this.dateLabel,
    required this.timeLabel,
    required this.filled,
    this.isDaycare = false,
    this.locationName = '',
    this.photosLoading = false,
    this.photosError = '',
    this.extra,
    this.footer,
    this.editFieldBuilder,
    this.editPhotoBuilder,
    this.stableLayout = false,
    this.composition = const DailyCarePhotoComposition(),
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
  final bool stableLayout;
  final DailyCareSettingModel setting;
  final DailyCareStayInfo stay;
  final String shopName, sessionName, dateLabel, timeLabel;
  final Widget navigation;
  final Map<String, List<DailyCareReferenceValue>> groups;
  final List<DailyCarePhotoModel> photos;
  final bool filled, photosLoading;
  final String photosError;
  final bool isDaycare;
  final String locationName;
  final Widget? extra, footer;
  final DailyCarePhotoComposition composition;
  String get style => setting.journalTemplate;
  Color get ink => Color(
    setting.journalHeader.inkColorArgb == 0
        ? 0xFF62442E
        : setting.journalHeader.inkColorArgb,
  );
  bool get story => style == 'storybook';
  bool get forest => style == 'forest';
  bool get magazine => style == 'magazine';
  bool get letter => style == 'letter';
  double get gap => setting.cardGap.clamp(6, 18).toDouble();
  List<DailyCarePhotoModel> get activePhotos => composition.arrange(photos);
  bool get hasPhotos =>
      activePhotos.isNotEmpty &&
      setting.journalDisplay.showPhotoSection &&
      setting.resolvedJournalCards['photos']!.visible;
  String get title =>
      '${stay.pets.isEmpty ? '寶貝' : stay.petNamesText}的${letter || style == 'bento' || isDaycare ? '照護回報' : '住宿日記'}';

  TextStyle text(double size, {bool bold = false, Color? color}) => TextStyle(
    fontSize: size,
    height: 1.45,
    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
    color: color ?? ink,
    fontFamilyFallback: const ['NotoSansTC'],
    fontFamily: story
        ? 'KleeOne'
        : magazine
        ? 'NotoSerifTC'
        : letter
        ? 'KleeOne'
        : null,
  );
  Widget heading() => Padding(
    padding: EdgeInsets.fromLTRB(4, magazine || story ? 0 : 25, 4, 8),
    child: Column(
      crossAxisAlignment: magazine
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cottage_outlined, color: ink, size: 24),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                shopName.isEmpty ? 'PetNest 貓咪旅店' : shopName,
                style: text(magazine ? 18 : 16, bold: true),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (story)
          DailyCareOpenBook(
            child: Text(
              title,
              style: text(23, bold: true),
              textAlign: TextAlign.center,
            ),
          )
        else
          Text(
            title,
            style: text(magazine ? 32 : 26, bold: true),
            textAlign: magazine ? TextAlign.left : TextAlign.center,
          ),
        if (magazine) Text('DAILY CARE REPORT', style: text(9)),
      ],
    ),
  );
  Widget summary({bool compact = false}) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: story
          ? const Color(0xFFFFE7B5).withValues(alpha: .38)
          : Colors.white.withValues(alpha: (forest || letter) ? .45 : .82),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ink.withValues(alpha: .12)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact)
          Text(isDaycare ? '安親資訊' : '住宿資訊', style: text(14, bold: true)),
        for (final pair in <(String, String)>[
          (
            isDaycare ? '方案／房間' : '房間',
            locationName.isEmpty ? stay.roomName : locationName,
          ),
          (isDaycare ? '安親寵物' : '入住寵物', stay.petNamesText),
          (isDaycare ? '服務日期' : '住宿日期', stay.stayDateText),
          ('目前查看', '$dateLabel・$sessionName'),
          ('填寫', timeLabel),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Wrap(
              spacing: 8,
              children: [
                Text(pair.$1, style: text(10)),
                Text(
                  pair.$2.isEmpty ? '—' : pair.$2,
                  style: text(11, bold: true),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            editFieldBuilder != null
                ? '填寫中・尚未送出'
                : filled
                ? '✓ 已填寫'
                : '尚未填寫',
            style: text(10, bold: true, color: const Color(0xFF3B7055)),
          ),
        ),
      ],
    ),
  );
  Widget photo(
    BuildContext context,
    int index, {
    double ratio = 1.3,
    double angle = 0,
  }) {
    if (index >= activePhotos.length) return const SizedBox.shrink();
    final child = AspectRatio(
      aspectRatio: ratio,
      child: editPhotoBuilder != null
          ? editPhotoBuilder!(context, activePhotos[index], index, ratio)
          : DailyCarePhotoGallery(
              photos: activePhotos,
              composition: composition,
              style: style,
              radius: setting.photoRadius,
            ).buildPhoto(
              context,
              activePhotos[index],
              index,
              fit: story || forest || magazine ? BoxFit.cover : BoxFit.contain,
            ),
    );
    return Transform.rotate(angle: angle, child: child);
  }

  Widget photoStrip(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < activePhotos.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: photo(context, i, ratio: forest ? .85 : 1.1)),
      ],
    ],
  );
  Widget photoPanel(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(Icons.camera_alt_outlined, size: 19, color: ink),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '本場照片・${activePhotos.length}張',
              style: text(14, bold: true),
            ),
          ),
          Text('點開看原圖', style: text(10)),
        ],
      ),
      const SizedBox(height: 8),
      photoStrip(context),
    ],
  );
  Color color(String key) => switch (key) {
    'environment' => const Color(0xFFDCEFF8),
    'toilet' => const Color(0xFFF9E0DF),
    'food' => const Color(0xFFFFEACD),
    'activity' => const Color(0xFFDDEFF7),
    'relax' => const Color(0xFFE8F1D8),
    _ => const Color(0xFFFFF8E8),
  };
  String label(String key) => switch (key) {
    'environment' => '環境狀況',
    'toilet' => '大小便狀況',
    'food' => '生活狀況',
    'activity' => '活動與玩樂',
    'relax' => '放鬆與用品',
    'generalNote' => '管家小記',
    _ => '其他紀錄',
  };
  Widget itemIcon(DailyCareReferenceValue item, {double size = 18}) =>
      DailyCareFieldIcon(
        fieldKey: item.fieldKey,
        setting: setting,
        size: size,
        monochrome: magazine || forest || letter,
        color: ink,
      );
  Widget _editable(DailyCareReferenceValue item, Widget child) =>
      editFieldBuilder?.call(item.fieldKey, item.label, child) ?? child;
  Widget values(String key, {bool horizontal = false}) {
    if (key == 'environment' && !forest && !letter) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in groups[key] ?? <DailyCareReferenceValue>[])
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      itemIcon(item, size: 21),
                      const SizedBox(width: 4),
                      Flexible(child: Text(item.label, style: text(11))),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _editable(
                      item,
                      Text(
                        item.value,
                        style: text(magazine ? 40 : 23, bold: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, c) => Wrap(
        spacing: story && key == 'toilet' ? 6 : 8,
        runSpacing: 8,
        children: [
          for (final item in groups[key] ?? <DailyCareReferenceValue>[])
            if (item.longText)
              SizedBox(
                width: c.maxWidth,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.fieldKey.isNotEmpty) ...[
                      itemIcon(item, size: 20),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: _editable(
                        item,
                        Text(
                          '${item.label.isEmpty ? '' : '${item.label}：'}${item.value}',
                          style: text(
                            13,
                            color: DailyCareConditionTone.colorFor(item.value),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth),
                child: Wrap(
                  spacing: story && key == 'toilet' ? 2 : 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    itemIcon(item, size: story && key == 'toilet' ? 14 : 18),
                    Text(
                      item.label,
                      style: text(story && key == 'toilet' ? 10 : 12),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: story && key == 'toilet' ? 4 : 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            DailyCareConditionTone.fillFor(item.value) ??
                            (item.value == '無'
                                ? const Color(0xFFE3DFD8)
                                : ink.withValues(alpha: .1)),
                        borderRadius: BorderRadius.circular(magazine ? 3 : 12),
                      ),
                      child: _editable(
                        item,
                        DailyCareConditionText(
                          item.value,
                          style: text(
                            story && key == 'toilet' ? 10 : 12,
                            bold: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget section(String key, {bool horizontal = false}) {
    final layout =
        setting.resolvedJournalCards[key] ??
        DailyCareJournalCardLayout(key: key);
    if (story) {
      final iconKey =
          const {
            'environment': 'temperature',
            'toilet': 'litterBox',
            'food': 'dryFood',
            'activity': 'toyBall',
            'relax': 'catnip',
            'generalNote': 'generalNote',
          }[key] ??
          'generalNote';
      return DailyCareStoryPanel(
        key: ValueKey('reference-section-$key'),
        title: label(key),
        color: color(key),
        ink: ink,
        icon: layout.iconAssetId.isNotEmpty
            ? DailyCareTitleIcon(layout: layout, color: ink)
            : DailyCareFieldIcon(fieldKey: iconKey, setting: setting, size: 39),
        decoration: ['activity', 'relax'].contains(key)
            ? DailyCareFieldIcon(
                fieldKey: key == 'activity' ? 'jumpPlatform' : 'catGrass',
                setting: setting,
                size: 43,
              )
            : null,
        child: values(key),
      );
    }
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (layout.iconAssetId.isNotEmpty)
          DailyCareTitleIcon(layout: layout, color: ink)
        else
          DailyCareFieldIcon(
            fieldKey:
                const {
                  'environment': 'temperature',
                  'toilet': 'litterBox',
                  'food': 'dryFood',
                  'activity': 'toyBall',
                  'relax': 'catnip',
                  'generalNote': 'generalNote',
                }[key] ??
                'generalNote',
            setting: setting,
            size: story ? 16 : 25,
            monochrome: magazine || forest || letter,
            color: ink,
          ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label(key),
            style: text(
              magazine
                  ? 15
                  : story
                  ? 10.5
                  : 14,
              bold: true,
            ),
          ),
        ),
      ],
    );
    final badge = story || style == 'bento'
        ? DailyCareTitleRibbon(
            color: Color.lerp(color(key), ink, .1)!,
            child: heading,
          )
        : heading;
    final content = LayoutBuilder(
      builder: (context, c) {
        if (horizontal && c.maxWidth > 270 && key != 'generalNote') {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: c.maxWidth > 350 ? 130 : 105, child: badge),
              const SizedBox(width: 8),
              Expanded(child: values(key, horizontal: true)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: Alignment.centerLeft, child: badge),
            const SizedBox(height: 8),
            values(key),
          ],
        );
      },
    );
    if (story || style == 'bento') {
      return DailyCareReportFrame(
        key: ValueKey('reference-section-$key'),
        fill: color(key).withValues(alpha: story ? .68 : .92),
        ink: ink,
        radius: story ? 20 : 25,
        padding: story ? 7 : setting.cardPadding,
        note: key == 'generalNote',
        child: content,
      );
    }
    return Container(
      key: ValueKey('reference-section-$key'),
      padding: EdgeInsets.all(setting.cardPadding),
      decoration: BoxDecoration(
        color: forest
            ? const Color(0xFFEEE8D8).withValues(alpha: .65)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(setting.cardRadius),
        border: Border(bottom: BorderSide(color: ink.withValues(alpha: .22))),
      ),
      child: content,
    );
  }

  bool visible(String key) =>
      groups.containsKey(key) &&
      (setting.resolvedJournalCards[key]?.visible ?? true);
  Widget pair(Widget a, Widget b) => LayoutBuilder(
    builder: (context, c) =>
        c.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.4
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              a,
              SizedBox(height: gap),
              b,
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              SizedBox(width: gap),
              Expanded(child: b),
            ],
          ),
  );
  Widget allSections() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final key in [
        'environment',
        'toilet',
        'food',
        'activity',
        'relax',
        'other',
      ])
        if (visible(key)) ...[
          section(key, horizontal: forest || letter || style == 'bento'),
          SizedBox(height: gap),
        ],
    ],
  );
  Widget note() =>
      visible('generalNote') ? section('generalNote') : const SizedBox.shrink();
  Widget storyCollage(BuildContext context) =>
      !stableLayout && editFieldBuilder == null
      ? _legacyStoryCollage(context)
      : Column(
          key: const ValueKey('storybook-layered-collage'),
          children: [
            heading(),
            navigation,
            if (hasPhotos) ...[
              const SizedBox(height: 16),
              if (activePhotos.length == 1)
                photo(context, 0, ratio: 1.2)
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: photo(context, 0, ratio: .76, angle: -.025),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          photo(context, 1, ratio: 1.2, angle: .035),
                          if (activePhotos.length > 2) ...[
                            const SizedBox(height: 12),
                            photo(context, 2, ratio: 1.35, angle: -.025),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ],
        );

  Widget _legacyStoryCollage(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final w = constraints.maxWidth;
      if (MediaQuery.textScalerOf(context).scale(1) > 1.3 || w < 290) {
        return Column(
          children: [
            heading(),
            navigation,
            const SizedBox(height: 12),
            if (hasPhotos) photoStrip(context),
          ],
        );
      }
      if (!hasPhotos) return Column(children: [heading(), navigation]);
      return SizedBox(
        key: const ValueKey('storybook-layered-collage'),
        height: activePhotos.length > 1 ? w * 1.08 : w * .78,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -8,
              top: 8,
              width: w * .49,
              child: Transform.rotate(
                angle: -.045,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(w * .18),
                    bottomRight: Radius.circular(w * .14),
                  ),
                  child: photo(context, 0, ratio: .76),
                ),
              ),
            ),
            Positioned(
              left: w * .35,
              right: -4,
              top: 55,
              child: Transform.rotate(angle: .035, child: heading()),
            ),
            Positioned(
              left: w * .48,
              right: -2,
              top: w * .45,
              child: navigation,
            ),
            if (activePhotos.length > 1)
              Positioned(
                left: w * .28,
                top: w * .66,
                width: w * .44,
                child: photo(context, 1, ratio: 1.2, angle: -.16),
              ),
            if (activePhotos.length > 2)
              Positioned(
                right: -1,
                top: w * .73,
                width: w * .45,
                child: photo(context, 2, ratio: 1.35, angle: .12),
              ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    if (story) {
      children.add(storyCollage(context));
      children.add(const SizedBox(height: 8));
      children.add(
        pair(
          summary(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (visible('environment')) section('environment'),
              SizedBox(height: gap),
              if (visible('toilet')) section('toilet'),
            ],
          ),
        ),
      );
      children.add(SizedBox(height: gap));
      children.add(
        LayoutBuilder(
          builder: (context, c) {
            final keys = ['food', 'activity', 'relax'].where(visible).toList();
            final columns =
                c.maxWidth >= 330 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.2
                ? 3
                : 1;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final k in keys)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * gap) / columns,
                    child: Transform.rotate(
                      angle: k == 'food'
                          ? -.025
                          : k == 'activity'
                          ? .018
                          : -.018,
                      child: Padding(
                        padding: EdgeInsets.only(top: k == 'activity' ? 5 : 0),
                        child: section(k),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
      if (visible('other')) {
        children.add(section('other'));
      }
      children.add(SizedBox(height: gap));
      children.add(note());
    } else if (forest) {
      children.add(heading());
      children.add(navigation);
      children.add(SizedBox(height: gap));
      children.add(
        hasPhotos
            ? pair(photo(context, 0, ratio: 1.25, angle: -.025), summary())
            : summary(),
      );
      children.add(SizedBox(height: gap));
      children.add(allSections());
      children.add(
        hasPhotos
            ? pair(
                Column(
                  children: [
                    Text(
                      '本場照片・${activePhotos.length}張',
                      style: text(14, bold: true),
                    ),
                    const SizedBox(height: 8),
                    if (activePhotos.length > 1)
                      Row(
                        children: [
                          for (var i = 1; i < activePhotos.length; i++) ...[
                            if (i > 1) const SizedBox(width: 6),
                            Expanded(child: photo(context, i, ratio: .85)),
                          ],
                        ],
                      ),
                  ],
                ),
                note(),
              )
            : note(),
      );
    } else if (magazine) {
      children.add(
        pair(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heading(), navigation],
          ),
          hasPhotos
              ? Column(
                  children: [
                    photo(context, 0, ratio: 1.1),
                    if (activePhotos.length > 1) ...[
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          for (var i = 1; i < activePhotos.length; i++) ...[
                            if (i > 1) const SizedBox(width: 7),
                            Expanded(child: photo(context, i, ratio: .8)),
                          ],
                        ],
                      ),
                    ],
                  ],
                )
              : summary(compact: true),
        ),
      );
      if (visible('environment')) children.add(section('environment'));
      children.add(
        LayoutBuilder(
          builder: (context, c) {
            final keys = [
              'toilet',
              'food',
              'activity',
              'relax',
            ].where(visible).toList();
            final columns =
                c.maxWidth >= 370 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.2
                ? 4
                : c.maxWidth >= 300
                ? 2
                : 1;
            return Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final k in keys)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 8) / columns,
                    child: section(k),
                  ),
              ],
            );
          },
        ),
      );
      children.add(SizedBox(height: gap));
      if (visible('other')) {
        children.add(section('other'));
      }
      children.add(note());
      children.add(SizedBox(height: gap));
      children.add(summary(compact: true));
    } else {
      children.add(heading());
      children.add(navigation);
      children.add(SizedBox(height: gap));
      children.add(summary(compact: true));
      children.add(SizedBox(height: gap));
      if (style == 'bento') {
        if (visible('environment') && visible('toilet')) {
          children.add(pair(section('environment'), section('toilet')));
        }
        children.add(SizedBox(height: gap));
        for (final k in ['food', 'activity', 'relax', 'other']) {
          if (visible(k)) {
            children.add(section(k, horizontal: true));
            children.add(SizedBox(height: gap));
          }
        }
      } else {
        children.add(allSections());
      }
      children.add(note());
      if (hasPhotos) {
        children.add(SizedBox(height: gap));
        children.add(
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: style == 'bento'
                  ? const Color(0xFFE9F0F8)
                  : Colors.white.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: photoPanel(context),
          ),
        );
      }
    }
    if (photosLoading) children.add(Text('照片載入中…', style: text(12)));
    if (photosError.isNotEmpty) {
      children.add(Text(photosError, style: text(12)));
    }
    if (photos.isNotEmpty && activePhotos.isEmpty) {
      children.add(Text('照片保存期限已結束，照護文字紀錄仍會保留。', style: text(12)));
    }
    if (extra != null) children.add(extra!);
    children.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          '照片於服務結束後保留24小時，請及時下載。\n照護文字紀錄持續保留。',
          style: text(10),
          textAlign: TextAlign.center,
        ),
      ),
    );
    if (footer != null) children.add(footer!);
    return SingleChildScrollView(
      child: RepaintBoundary(
        key: const ValueKey('reference-report-sheet'),
        child: Container(
          key: ValueKey('care-template-banner-$style'),
          decoration: BoxDecoration(
            color: magazine
                ? const Color(0xFFFFFDF8)
                : setting.resolvedPageColor(),
            image: magazine
                ? null
                : DecorationImage(
                    image: AssetImage(
                      'assets/images/care_${style}_paper_v3.png',
                    ),
                    fit: BoxFit.fill,
                  ),
          ),
          padding: EdgeInsets.fromLTRB(
            story ? 22 : 14,
            story
                ? 63
                : magazine
                ? 14
                : 12,
            story ? 22 : 14,
            story ? 120 : 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
