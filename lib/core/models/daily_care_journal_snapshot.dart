import 'daily_care_record_model.dart';
import 'daily_care_setting_model.dart';

class DailyCareJournalSnapshot {
  DailyCareJournalSnapshot._();
  static const fields = <String>[
    'backgroundType',
    'backgroundColorKey',
    'backgroundImageUrl',
    'backgroundImagePath',
    'backgroundImageFit',
    'backgroundImageFade',
    'cardBackgroundType',
    'cardBackgroundPreset',
    'cardBackgroundImageUrl',
    'cardBackgroundImagePath',
    'cardBackgroundImageFit',
    'cardBackgroundImageFade',
    'pageBackgroundSource',
    'pageBackgroundAssetId',
    'cardDefaultSurfaceMode',
    'cardDefaultBackgroundAssetId',
    'enabledFields',
    'customFields',
    'photoEnabled',
    'logoVisible',
    'textColorKey',
    'accentColorKey',
    'iconSize',
    'iconColorKey',
    'categoryIcons',
    'cardRadius',
    'cardPadding',
    'journalTemplate',
    'cardGap',
    'showCardBorder',
    'photoRadius',
    'journalDisplay',
    'journalCards',
    'journalHeader',
  ];
  static Map<String, dynamic> capture(DailyCareSettingModel setting) {
    final raw = setting.toMap();
    return {
      'schemaVersion': 1,
      for (final key in fields)
        if (raw.containsKey(key)) key: raw[key],
    };
  }

  static Map<String, dynamic> baselineForSave(DailyCareSettingModel current) =>
      current.legacyJournalSnapshot.isNotEmpty
      ? Map<String, dynamic>.from(current.legacyJournalSnapshot)
      : capture(current);
  static DailyCareSettingModel resolve(
    DailyCareSettingModel live,
    DailyCareRecordModel? record,
  ) {
    if (record == null ||
        (!record.countsAsCompleted && record.petReports.isEmpty)) {
      return live;
    }
    final saved = record.journalSnapshot.isNotEmpty
        ? record.journalSnapshot
        : live.legacyJournalSnapshot;
    if (saved.isEmpty) return live;
    final defaults = const DailyCareSettingModel().toMap();
    return DailyCareSettingModel.fromMap({
      ...live.toMap(),
      for (final key in fields)
        key: saved.containsKey(key) ? saved[key] : defaults[key],
    });
  }
}
