import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_stay_info.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';

void main() {
  for (final template in ['', 'storybook', 'forest', 'magazine', 'bento', 'letter']) {
    for (final pet in [false, true]) {
      testWidgets('$template ${pet ? '逐寵' : '整場'}顯示員工暱稱', (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final record = DailyCareRecordModel(
          id: 'r', shopId: 's', bookingId: 'b', roomId: 'room', roomName: '101',
          recordDate: DateTime(2026, 12, 10), sessionIndex: 0, sessionName: '上午',
          values: const {'temperature': 28}, petNotes: const {}, photoCount: 0,
          createdAt: null, updatedAt: null, reporterName: pet ? '' : '小花',
          petReports: pet ? const {'p': {'name': '小米', 'reporterName': '小花', 'values': {'note': '正常'}}} : const {},
        );
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: DailyCareJournalRenderer(
          setting: DailyCareSettingModel(journalTemplate: template),
          stay: const DailyCareStayInfo(roomName: '101', pets: [DailyCareStayPet(name: '小米', photoUrl: '')]),
          dateKeys: const ['20261210'], selectedDateKey: '20261210', sessionTabs: const [],
          selectedSessionIndex: 0, record: record,
        ))));
        await tester.pumpAndSettle();
        expect(find.text('回報人員：小花'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
