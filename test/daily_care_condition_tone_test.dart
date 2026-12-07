import 'daily_care_selected_templates_test.dart' as fixture;
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_condition_tone.dart';
import 'package:petnest_saas/core/widgets/daily_care_condition_text.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_stay_info.dart';
import 'package:petnest_saas/features/room/widgets/daily_care_record_editor.dart';

void main() {
  test('four observations have distinct colors and readable light fills', () {
    final colors = <Color>{};
    for (final value in ['正常', '異常', '偏少', '偏多']) {
      final ink = DailyCareConditionTone.colorFor(value)!;
      final fill = DailyCareConditionTone.fillFor(value)!;
      colors.add(ink);
      expect(
        (fill.computeLuminance() + .05) / (ink.computeLuminance() + .05),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(colors.length, 4);
    expect(DailyCareConditionTone.colorFor('無'), isNull);
    expect(
      DailyCareConditionTone.directionFor('偏少'),
      Icons.arrow_downward_rounded,
    );
    expect(
      DailyCareConditionTone.directionFor('偏多'),
      Icons.arrow_upward_rounded,
    );
  });
  testWidgets('customer values use colors without directional arrows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final value in ['正常', '異常', '偏少', '偏多'])
                DailyCareConditionText(
                  value,
                  style: const TextStyle(fontSize: 13, color: Colors.black),
                ),
            ],
          ),
        ),
      ),
    );
    for (final value in ['正常', '異常', '偏少', '偏多'])
      expect(
        tester.widget<Text>(find.text(value)).style!.color,
        DailyCareConditionTone.colorFor(value),
      );
    expect(find.byIcon(Icons.arrow_downward_rounded), findsNothing);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
  });
  testWidgets(
    'all reference customer templates show the four shared status colors',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final record = DailyCareRecordModel.fromMap(
        id: 'r1',
        map: {
          ...fixture.record().toMap(),
          'values': {
            'temperature': 28,
            'humidity': 60,
            'stool': '正常',
            'urine': '異常',
            'water': '偏少',
            'dryFood': '偏多',
          },
        },
      );
      for (final preset in dailyCareAppearancePresets.take(5)) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DailyCareJournalRenderer(
                setting: preset.apply(const DailyCareSettingModel()),
                stay: fixture.stay,
                dateKeys: const ['2026/09/16'],
                selectedDateKey: '2026/09/16',
                sessionTabs: const [],
                selectedSessionIndex: 0,
                record: record,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final value in ['正常', '異常', '偏少', '偏多']) {
          final matches = find.byWidgetPredicate(
            (widget) =>
                widget is Text && (widget.data?.endsWith(value) ?? false),
          );
          expect(matches, findsWidgets, reason: '${preset.id}/$value');
          for (final text in tester.widgetList<Text>(matches))
            expect(
              text.style?.color,
              DailyCareConditionTone.colorFor(value),
              reason: '${preset.id}/$value',
            );
        }
        expect(tester.takeException(), isNull, reason: preset.id);
      }
    },
  );
  testWidgets('selected editor conditions use the shared semantic color', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyCareRecordEditor(
            shopId: 's',
            bookingId: 'b',
            roomId: 'r',
            roomName: 'A1',
            recordDate: DateTime(2026, 12, 2),
            sessionIndex: 0,
            sessionName: 'first',
            enabledFields: const [],
            customFields: const [],
            photoEnabled: false,
            showTaskSummary: false,
            initialSetting: const DailyCareSettingModel(),
            initialStay: const DailyCareStayInfo(roomName: 'A1', pets: []),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final value in ['正常', '異常', '偏少', '偏多']) {
      final label = find.text(value).first;
      await tester.ensureVisible(label);
      await tester.tap(label);
      await tester.pump();
      final chip = find
          .ancestor(of: label, matching: find.byType(ChoiceChip))
          .first;
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      expect(
        tester.widget<ChoiceChip>(chip).selectedColor,
        DailyCareConditionTone.fillFor(value),
      );
      expect(
        tester.widget<Text>(label).style!.color,
        DailyCareConditionTone.colorFor(value),
      );
    }
    expect(tester.takeException(), isNull);
  });
}
