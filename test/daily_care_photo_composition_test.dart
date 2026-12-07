import 'package:petnest_saas/core/widgets/daily_care_editable_photo.dart';
import 'daily_care_selected_templates_test.dart' as fixture;
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_photo_composition.dart';
import 'package:petnest_saas/core/models/daily_care_photo_model.dart';
import 'package:petnest_saas/core/widgets/daily_care_photo_composer.dart';
import 'package:petnest_saas/core/widgets/daily_care_composed_photo.dart';

DailyCarePhotoModel photo(String id) => DailyCarePhotoModel(
  id: id,
  shopId: 's',
  bookingId: 'b',
  roomId: 'r',
  roomName: 'A1',
  recordDate: DateTime(2026, 12, 1),
  sessionIndex: 0,
  sessionName: 'one',
  previewUrl: 'assets/images/booking_demo_ginger_v1.jpg',
  previewStoragePath: '',
  createdAt: null,
);
void main() {
  testWidgets('frame minus button shrinks below 100 percent', (tester) async {
    Map<String, dynamic>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 220,
            child: DailyCareEditablePhoto(
              photo: photo('a'),
              crop: {'id': 'a', 'zoom': 1.0, 'x': 0.0, 'y': 0.0},
              menuItems: const [],
              onSelect: (_) {},
              onCrop: (value) => result = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('縮小取景'));
    await tester.pumpAndSettle();
    expect(result!['zoom'], .75);
    expect(tester.takeException(), isNull);
  });

  test('zoom below original size is preserved through save and reload', () {
    final layout = DailyCarePhotoComposition.decode({
      'slots': [
        {'id': 'a', 'zoom': .5},
        {'id': 'b', 'zoom': -1},
      ],
    });
    final restored = DailyCarePhotoComposition.decode(layout.encode());
    expect(restored.crop('a')['zoom'], .5);
    expect(restored.crop('b')['zoom'], .25);
  });

  testWidgets(
    'saved storybook report honors selected IDs and crop after reload',
    (tester) async {
      tester.view.physicalSize = const Size(430, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final bytes = (await rootBundle.load(
        'assets/images/booking_demo_ginger_v1.jpg',
      )).buffer.asUint8List();
      final composition = DailyCarePhotoComposition.decode({
        'slots': [
          {'id': 'c', 'zoom': 2, 'x': .5, 'y': -.5},
          {'id': 'a'},
        ],
        'hidden': ['b'],
      });
      final saved = DailyCareRecordModel.fromMap(
        id: 'r1',
        map: {
          ...fixture.record().toMap(),
          'values': {
            ...fixture.record().values,
            DailyCarePhotoComposition.key: composition.encode(),
          },
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyCareJournalRenderer(
                setting: dailyCareAppearancePresets
                    .firstWhere((p) => p.id == 'storybook')
                    .apply(const DailyCareSettingModel()),
                stay: fixture.stay,
                dateKeys: const ['2026/09/16'],
                selectedDateKey: '2026/09/16',
                sessionTabs: const [],
                selectedSessionIndex: 0,
                record: saved,
                showPhotoSection: true,
                photosBoundToSelectedRecord: true,
                photos: [
                  for (final id in ['b', 'a', 'c'])
                    fixture.photo(id, bytes: bytes),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final composed = tester
          .widgetList<DailyCareComposedPhoto>(
            find.byType(DailyCareComposedPhoto),
          )
          .toList();
      expect(composed.map((w) => w.photo.id), ['c', 'a']);
      expect(composed.first.crop['zoom'], 2);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'legacy defaults preserve all photos; saved arrangement survives changed stream order',
    () {
      final photos = [photo('a'), photo('b'), photo('c')];
      expect(
        const DailyCarePhotoComposition().arrange(photos).map((p) => p.id),
        ['a', 'b', 'c'],
      );
      final composition = DailyCarePhotoComposition.decode({
        'slots': [
          {'id': 'c', 'x': .4, 'y': -.8, 'zoom': 2},
          {'id': 'a'},
        ],
        'hidden': ['b'],
      });
      final restored = DailyCarePhotoComposition.decode(composition.encode());
      expect(restored.arrange(photos.reversed.toList()).map((p) => p.id), [
        'c',
        'a',
      ]);
      expect(restored.crop('c')['zoom'], 2);
      expect(restored.remap({'c': 'server-c'}).slots.first['id'], 'server-c');
      expect(restored.arrange([photo('a')]).single.id, 'a');
    },
  );
  test(
    'invalid data is bounded and hidden all is allowed without deleting originals',
    () {
      expect(DailyCarePhotoComposition.decode('invalid').slots, isEmpty);
      final composition = DailyCarePhotoComposition.decode({
        'slots': [
          {'id': 'a', 'x': 90, 'y': -90, 'zoom': 500},
          {'id': 'a'},
        ],
        'hidden': ['a'],
      });
      expect(composition.slots.length, 1);
      expect(composition.crop('a'), {
        'id': 'a',
        'x': 1.0,
        'y': -1.0,
        'zoom': 3.0,
      });
      expect(composition.arrange([photo('a')]), isEmpty);
    },
  );
  for (final width in [390.0, 1200.0]) {
    testWidgets('compose order visibility crop on width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      DailyCarePhotoComposition? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<DailyCarePhotoComposition>(
                        MaterialPageRoute(
                          builder: (_) => DailyCarePhotoComposer(
                            photos: [photo('a'), photo('b'), photo('c')],
                            initial: const DailyCarePhotoComposition(),
                            storybook: true,
                          ),
                        ),
                      );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('往後移').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      final slider = find.byType(Slider).first;
      tester.widget<Slider>(slider).onChanged!(2.0);
      await tester.pumpAndSettle();
      await tester.tap(find.text('套用照片編排'));
      await tester.pumpAndSettle();
      expect(result!.hidden, ['b']);
      expect(
        result!.arrange([photo('a'), photo('b'), photo('c')]).map((p) => p.id),
        ['a', 'c'],
      );
      expect(result!.crop('a')['zoom'], 2);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('crop uses same normalized framing in preview and report', (
    tester,
  ) async {
    await rootBundle.load('assets/images/booking_demo_ginger_v1.jpg');
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 150,
          height: 180,
          child: DailyCareComposedPhoto(
            photo: photo('a'),
            crop: {'id': 'a', 'x': .5, 'y': -.5, 'zoom': 2},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fitted = tester.widget<FittedBox>(find.byType(FittedBox));
    expect(fitted.alignment, const Alignment(.5, -.5));
    expect(fitted.fit, BoxFit.cover);
    expect(tester.takeException(), isNull);
  });
}
