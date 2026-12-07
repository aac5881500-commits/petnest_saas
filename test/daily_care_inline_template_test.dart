import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_photo_composition.dart';
import 'package:petnest_saas/core/widgets/daily_care_editable_photo.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:petnest_saas/features/room/widgets/daily_care_record_editor.dart';
import 'daily_care_selected_templates_test.dart' as fixture;

void main() {
  for (final width in [390.0, 1200.0]) {
    testWidgets(
      'editor and customer sections have identical geometry at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final bytes = (await rootBundle.load(
          'assets/images/booking_demo_ginger_v1.jpg',
        )).buffer.asUint8List();
        final setting = dailyCareAppearancePresets
            .firstWhere((p) => p.id == 'storybook')
            .apply(const DailyCareSettingModel())
            .copyWith(
              enabledFields: ['water', 'toyBall', 'catnip', 'generalNote'],
            );
        Future<Map<String, Rect>> measure(bool edit) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: DailyCareJournalRenderer(
                    setting: setting,
                    stay: fixture.stay,
                    dateKeys: const ['2026/09/16'],
                    selectedDateKey: '2026/09/16',
                    sessionTabs: const [],
                    selectedSessionIndex: 0,
                    record: DailyCareRecordModel.fromMap(
                      id: 'r1',
                      map: {
                        ...fixture.record().toMap(),
                        'values': {
                          ...fixture.record().values,
                          '_templateLayoutVersion': 2,
                        },
                      },
                    ),
                    showPhotoSection: true,
                    photosBoundToSelectedRecord: true,
                    photos: [fixture.photo('a', bytes: bytes)],
                    editFieldBuilder: edit
                        ? (key, label, child) =>
                              GestureDetector(onTap: () {}, child: child)
                        : null,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          return {
            for (final key in [
              'environment',
              'toilet',
              'food',
              'activity',
              'relax',
              'generalNote',
            ])
              key: tester.getRect(
                find.byKey(ValueKey('reference-section-$key')),
              ),
          };
        }

        final edited = await measure(true);
        final customer = await measure(false);
        for (final key in edited.keys)
          expect(edited[key], customer[key], reason: key);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('inline header keeps quota details collapsed until requested', (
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
            recordDate: DateTime(2026, 12, 4),
            sessionIndex: 0,
            sessionName: 'one',
            enabledFields: const ['water'],
            customFields: const [],
            photoEnabled: false,
            showTaskSummary: false,
            initialSetting: dailyCareAppearancePresets
                .firstWhere((p) => p.id == 'storybook')
                .apply(const DailyCareSettingModel()),
            initialStay: fixture.stay,
            photosOverride: Stream.value([]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tile = find.byKey(const PageStorageKey('compact-care-report-info'));
    expect(tile, findsOneWidget);
    expect(find.text('回報資訊'), findsOneWidget);
    expect(tester.widget<ExpansionTile>(tile).initiallyExpanded, isFalse);
    await tester.tap(find.text('回報資訊'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1200.0]) {
    testWidgets(
      'template edits values and photo composition directly at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 1100);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final bytes = (await rootBundle.load(
          'assets/images/booking_demo_ginger_v1.jpg',
        )).buffer.asUint8List();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DailyCareRecordEditor(
                shopId: 's',
                bookingId: 'b',
                roomId: 'r',
                roomName: 'A1',
                recordDate: DateTime(2026, 12, 3),
                sessionIndex: 0,
                sessionName: 'one',
                enabledFields: const ['water', 'toyBall', 'generalNote'],
                customFields: const [],
                photoEnabled: true,
                showTaskSummary: false,
                initialSetting: dailyCareAppearancePresets
                    .firstWhere((p) => p.id == 'storybook')
                    .apply(const DailyCareSettingModel()),
                initialStay: fixture.stay,
                photosOverride: Stream.value([
                  for (final id in ['a', 'b', 'c'])
                    fixture.photo(id, bytes: bytes),
                ]),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DailyCareJournalRenderer), findsOneWidget);
        expect(
          find.byKey(const ValueKey('open-mobile-care-preview')),
          findsNothing,
        );
        expect(find.byType(DailyCareEditablePhoto), findsNWidgets(3));
        final water = find.byKey(const ValueKey('inline-field-water'));
        await tester.scrollUntilVisible(
          water,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(tester.element(water), alignment: .3);
        await tester.pumpAndSettle();
        await tester.tap(water);
        await tester.pumpAndSettle();
        await tester.tap(find.text('偏少').last);
        await tester.pumpAndSettle();
        var renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        expect(renderer.record!.values['water'], '偏少');
        final temp = find.byKey(const ValueKey('inline-field-temperature'));
        await Scrollable.ensureVisible(tester.element(temp), alignment: .3);
        await tester.pumpAndSettle();
        await tester.tap(temp);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('inline-input-temperature')),
          '27',
        );
        await tester.tap(find.text('套用'));
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();
        renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        expect(renderer.record!.values['temperature'], '27');
        final toy = find.byKey(const ValueKey('inline-field-toyBall'));
        await Scrollable.ensureVisible(tester.element(toy), alignment: .3);
        await tester.pumpAndSettle();
        await tester.tap(toy);
        await tester.pumpAndSettle();
        await tester.tap(find.text('有').last);
        await tester.pumpAndSettle();
        renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        expect(renderer.record!.values['toyBall'], '有');
        final note = find.byKey(const ValueKey('inline-field-generalNote'));
        await Scrollable.ensureVisible(tester.element(note), alignment: .3);
        await tester.pumpAndSettle();
        await tester.tap(note);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('inline-input-generalNote')),
          'direct template note',
        );
        await tester.tap(find.text('套用'));
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();
        final photo = tester
            .widgetList<DailyCareEditablePhoto>(
              find.byType(DailyCareEditablePhoto),
            )
            .first;
        photo.onCrop({'id': 'a', 'zoom': 2.0, 'x': .5, 'y': -.5});
        await tester.pumpAndSettle();
        renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        final composition = DailyCarePhotoComposition.decode(
          renderer.record!.values[DailyCarePhotoComposition.key],
        );
        expect(composition.slots.map((s) => s['id']), ['a', 'b', 'c']);
        expect(composition.crop('a')['zoom'], 2);
        tester
            .widgetList<DailyCareEditablePhoto>(
              find.byType(DailyCareEditablePhoto),
            )
            .first
            .onCrop({'id': 'a', 'zoom': .5, 'x': 0.0, 'y': 0.0});
        await tester.pumpAndSettle();
        renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        expect(
          DailyCarePhotoComposition.decode(
            renderer.record!.values[DailyCarePhotoComposition.key],
          ).crop('a')['zoom'],
          .5,
        );

        expect(renderer.record!.values['generalNote'], 'direct template note');
        // The frame's own menu swaps slots, without opening a preview/composer route.
        tester
            .widgetList<DailyCareEditablePhoto>(
              find.byType(DailyCareEditablePhoto),
            )
            .first
            .onSelect('c');
        await tester.pumpAndSettle();
        renderer = tester.widget<DailyCareJournalRenderer>(
          find.byType(DailyCareJournalRenderer),
        );
        expect(
          DailyCarePhotoComposition.decode(
            renderer.record!.values[DailyCarePhotoComposition.key],
          ).slots.first['id'],
          'c',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final preset in dailyCareAppearancePresets.take(5)) {
    testWidgets(
      '${preset.id} shows empty enabled fields without extra photo placeholders',
      (tester) async {
        tester.view.physicalSize = const Size(390, 1800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DailyCareRecordEditor(
                shopId: 's',
                bookingId: 'b',
                roomId: 'r',
                roomName: 'A1',
                recordDate: DateTime(2026, 12, 3),
                sessionIndex: 0,
                sessionName: 'one',
                enabledFields: const ['water', 'toyBall', 'generalNote'],
                customFields: const [],
                photoEnabled: true,
                showTaskSummary: false,
                initialSetting: preset.apply(const DailyCareSettingModel()),
                initialStay: fixture.stay,
                photosOverride: Stream.value([]),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('inline-field-water')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('inline-field-toyBall')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('inline-field-generalNote')),
          findsOneWidget,
        );
        expect(find.byType(DailyCareEditablePhoto), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
