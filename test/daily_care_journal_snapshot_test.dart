import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_journal_snapshot.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';

DailyCareRecordModel record({
  bool draft = false,
  Map<String, dynamic> snapshot = const {},
  Map<String, dynamic> pets = const {},
}) => DailyCareRecordModel(
  id: 'r',
  shopId: 's',
  bookingId: 'b',
  roomId: 'a',
  roomName: 'A',
  recordDate: DateTime(2026, 12, 1),
  sessionIndex: 0,
  sessionName: 'first',
  values: {'temperature': 28},
  petNotes: {},
  photoCount: 0,
  createdAt: null,
  updatedAt: null,
  reportStatus: draft ? 'draft' : 'completed',
  journalSnapshot: snapshot,
  petReports: pets,
);
void main() {
  final old = const DailyCareSettingModel(
    journalTemplate: 'storybook',
    cardRadius: 14,
  );
  final baseline = DailyCareJournalSnapshot.capture(old);
  final live = DailyCareSettingModel.fromMap({
    ...const DailyCareSettingModel(
      journalTemplate: 'minimal',
      cardRadius: 30,
      sessionCount: 2,
    ).toMap(),
    'legacyJournalSnapshot': baseline,
  });
  test(
    'old completed reports keep baseline while unsubmitted records use latest layout',
    () {
      expect(
        DailyCareJournalSnapshot.resolve(live, record()).journalTemplate,
        'storybook',
      );
      expect(
        DailyCareJournalSnapshot.resolve(
          live,
          record(draft: true),
        ).journalTemplate,
        'minimal',
      );
      expect(
        identical(DailyCareJournalSnapshot.resolve(live, null), live),
        isTrue,
      );
      expect(DailyCareJournalSnapshot.resolve(live, record()).sessionCount, 2);
    },
  );
  test(
    'new completed report owns its sent layout independently of later settings',
    () {
      final sent = record(
        snapshot: DailyCareJournalSnapshot.capture(
          const DailyCareSettingModel(journalTemplate: 'bento', cardRadius: 22),
        ),
      );
      final parsed = DailyCareRecordModel.fromMap(id: 'r', map: sent.toMap());
      expect(
        DailyCareJournalSnapshot.resolve(live, parsed).journalTemplate,
        'bento',
      );
      expect(DailyCareJournalSnapshot.resolve(live, parsed).cardRadius, 22);
      expect(
        DailyCareJournalSnapshot.resolve(
          live.copyWith(journalTemplate: 'classic'),
          parsed,
        ).journalTemplate,
        'bento',
      );
    },
  );
  test(
    'baseline is established once and preserved through settings serialization',
    () {
      final saved = DailyCareJournalSnapshot.baselineForSave(old);
      expect(saved['journalTemplate'], 'storybook');
      expect(
        DailyCareJournalSnapshot.baselineForSave(
          live.copyWith(journalTemplate: 'other'),
        ),
        baseline,
      );
      expect(
        DailyCareSettingModel.fromMap(live.toMap()).legacyJournalSnapshot,
        baseline,
      );
      expect(baseline.containsKey('sessionCount'), isFalse);
      expect(baseline.containsKey('enabled'), isFalse);
    },
  );
  test('partial publication freezes presentation but draft alone does not', () {
    final partial = DailyCareRecordModel.fromMap(
      id: 'r',
      map: {
        ...record(snapshot: baseline).toMap(),
        'reportStatus': 'partial',
        'petReports': {
          'cat': {
            'values': {'note': 'published'},
          },
        },
      },
    );
    expect(
      DailyCareJournalSnapshot.resolve(live, partial).journalTemplate,
      'storybook',
    );
  });
  test(
    'older sparse snapshots use presentation defaults, not newly added design values',
    () {
      final sent = record(
        snapshot: {'schemaVersion': 1, 'journalTemplate': 'classic'},
      );
      expect(
        DailyCareJournalSnapshot.resolve(live, sent).cardRadius,
        const DailyCareSettingModel().cardRadius,
      );
    },
  );
}
