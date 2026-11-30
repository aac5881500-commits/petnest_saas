import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/models/daily_care_photo_model.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_stay_info.dart';
import 'package:petnest_saas/core/widgets/daily_care_photo_gallery.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:petnest_saas/core/widgets/daily_care_card_surface.dart';
import 'package:petnest_saas/features/room/widgets/daily_care_record_editor.dart';
import 'package:petnest_saas/features/shop/widgets/daily_care_full_journal_preview.dart';

const stay = DailyCareStayInfo(
  roomName: 'A1',
  pets: [DailyCareStayPet(name: '小米', photoUrl: '')],
);
DailyCarePhotoModel photo(String id, {Uint8List? bytes, int session = 0}) =>
    DailyCarePhotoModel(
      id: id,
      shopId: 's',
      bookingId: 'b',
      roomId: 'r',
      roomName: 'A1',
      recordDate: DateTime(2026, 9, 16),
      sessionIndex: session,
      sessionName: '上午場',
      previewUrl: '',
      previewStoragePath: '',
      createdAt: null,
      localBytes: bytes,
    );
DailyCareRecordModel record() => DailyCareRecordModel(
  id: 'r1',
  shopId: 's',
  bookingId: 'b',
  roomId: 'r',
  roomName: 'A1',
  recordDate: DateTime(2026, 9, 16),
  sessionIndex: 0,
  sessionName: '上午場',
  values: const {
    'temperature': 28,
    'humidity': 60,
    'water': '正常',
    'stool': '正常',
    'urine': '偏少',
    'wandToy': '有',
    'generalNote': '測試完整照護',
  },
  petNotes: const {},
  photoCount: 0,
  createdAt: null,
  updatedAt: null,
);
void main() {
  test(
    'template identifier persists and local photo bytes never serialize',
    () {
      expect(DailyCareSettingModel.fromMap({}).journalTemplate, '');
      for (final preset in dailyCareAppearancePresets.take(5)) {
        final value = preset.apply(const DailyCareSettingModel());
        expect(
          DailyCareSettingModel.fromMap(value.toMap()).journalTemplate,
          preset.id,
        );
      }
      final p = photo('local', bytes: Uint8List.fromList([1, 2, 3]));
      expect(p.toMap().containsKey('localBytes'), false);
    },
  );
  testWidgets(
    'chosen templates render 0 to 3 photos on narrow and large-text screens',
    (tester) async {
      for (final preset in dailyCareAppearancePresets.take(5)) {
        for (final count in [0, 1, 2, 3]) {
          tester.view.physicalSize = const Size(320, 1200);
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(320, 1200),
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: DailyCareJournalRenderer(
                    setting: preset.apply(const DailyCareSettingModel()),
                    stay: stay,
                    dateKeys: const ['2026/09/16'],
                    selectedDateKey: '2026/09/16',
                    sessionTabs: const [],
                    selectedSessionIndex: 0,
                    record: record(),
                    photos: List.generate(count, (i) => photo('p$i')),
                    showPhotoSection: true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${preset.id}/$count');
          expect(
            find.byKey(ValueKey('care-template-banner-${preset.id}')),
            findsOneWidget,
          );
          if (count == 0) {
            expect(find.byType(DailyCarePhotoGallery), findsNothing);
          }
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
  testWidgets(
    'local photo opens without frame and retains the original bytes',
    (tester) async {
      final bytes = (await rootBundle.load(
        'assets/images/booking_demo_ginger_v1.jpg',
      )).buffer.asUint8List();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: DailyCarePhotoGallery(
                photos: [photo('p', bytes: bytes)],
                style: 'storybook',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final thumbnail = tester.widget<Image>(find.byType(Image).first);
      expect(thumbnail.fit, BoxFit.contain);
      await tester.tap(find.byKey(const ValueKey('care-photo-p')));
      await tester.pumpAndSettle();
      expect(find.text('原照片・未加框'), findsOneWidget);
      final full = tester.widget<Image>(find.byType(Image).last);
      expect((full.image as MemoryImage).bytes, same(bytes));
    },
  );
  testWidgets('download preview fetches once and displays unframed bytes', (
    tester,
  ) async {
    final bytes = (await rootBundle.load(
      'assets/images/booking_demo_ginger_v1.jpg',
    )).buffer.asUint8List();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyCareUnframedDownloadPreview(
            loadBytes: () async {
              calls++;
              return bytes;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('未加框下載照片'), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });
  testWidgets(
    'picking and removing a photo changes live customer draft without publishing',
    (tester) async {
      final bytes = (await rootBundle.load(
        'assets/images/booking_demo_ginger_v1.jpg',
      )).buffer.asUint8List();
      tester.view.physicalSize = const Size(900, 2300);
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
              recordDate: DateTime(2026, 9, 16),
              sessionIndex: 0,
              sessionName: '上午場',
              enabledFields: const ['water', 'generalNote'],
              customFields: const [],
              photoEnabled: true,
              showTaskSummary: false,
              initialSetting: dailyCareAppearancePresets.first.apply(
                const DailyCareSettingModel(),
              ),
              initialStay: stay,
              photosOverride: Stream.value([]),
              pickPhotoOverride: () async => bytes,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('本機選擇照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('本機選擇照片'));
      await tester.pumpAndSettle();
      var rendered = tester.widget<DailyCareJournalRenderer>(
        find.byType(DailyCareJournalRenderer),
      );
      expect(rendered.photos.length, 1);
      expect(rendered.photos.first.localBytes, same(bytes));
      expect(rendered.record!.values['water'], isNull);
      expect(find.textContaining('尚未送出'), findsOneWidget);
      for (var i = 1; i < 3; i++) {
        await tester.ensureVisible(find.text('本機選擇照片'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('本機選擇照片'));
        await tester.pumpAndSettle();
      }
      expect(find.text('本機選擇照片'), findsNothing);
      rendered = tester.widget<DailyCareJournalRenderer>(
        find.byType(DailyCareJournalRenderer),
      );
      expect(rendered.photos.length, 3);

      final remove = find
          .ancestor(
            of: find.byIcon(Icons.close),
            matching: find.byType(InkWell),
          )
          .first;
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      rendered = tester.widget<DailyCareJournalRenderer>(
        find.byType(DailyCareJournalRenderer),
      );
      expect(rendered.photos.length, 2);
      expect(tester.takeException(), isNull);
    },
  );
  final output = Platform.environment['PETNEST_SELECTED_CARE_PREVIEW'] ?? '';
  testWidgets('export actual five selected template previews', (tester) async {
    final loader = FontLoader('NotoSansTC')
      ..addFont(
        rootBundle.load('assets/fonts/NotoSansTC-VariableFont_wght.ttf'),
      );
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final (family, path) in [
      ('NotoSerifTC', 'assets/fonts/NotoSerifTC-VariableFont_wght.ttf'),
      ('KleeOne', 'assets/fonts/KleeOne-SemiBold.ttf'),
    ]) {
      final font = FontLoader(family)..addFont(rootBundle.load(path));
      await font.load();
    }

    tester.view.physicalSize = const Size(430, 2100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final preset in dailyCareAppearancePresets.take(5)) {
      final data = DailyCareJournalDemoData.build(
        setting: preset.apply(const DailyCareSettingModel()),
        isDaycare: false,
        sessionLabels: const [],
        sessionIndex: 0,
        selectedDateKey: '2026/09/16',
        showPhotos: true,
      );
      final key = GlobalKey();
      final setting = preset.apply(const DailyCareSettingModel());
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansTC'),
          home: RepaintBoundary(
            key: key,
            child: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: DailyCareJournalPageBackground(setting: setting),
                  ),
                  DailyCareJournalRenderer(
                    setting: setting,
                    stay: data.stay,
                    dateKeys: data.dateKeys,
                    selectedDateKey: '2026/09/16',
                    sessionTabs: data.sessionTabs,
                    selectedSessionIndex: 0,
                    record: data.record,
                    photos: data.photos,
                    showPhotoSection: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        for (final asset in [
          'assets/images/booking_demo_ginger_v1.jpg',
          'assets/images/booking_demo_tabby_v1.jpg',
          'assets/images/care_storybook_header_v1.png',
          'assets/images/care_forest_header_v1.png',
          'assets/images/care_letter_header_v1.png',
          for (final id in ['storybook', 'forest', 'bento', 'letter'])
            'assets/images/care_${id}_paper_v3.png',
          for (final id in ['rest', 'meal', 'play'])
            'assets/images/care_demo_${id}_v2.png',
        ]) {
          await precacheImage(AssetImage(asset), key.currentContext!);
        }
      });
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final target = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('reference-report-sheet')),
        );
        final img = await target.toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$output-${preset.id}.png',
        ).writeAsBytes(png!.buffer.asUint8List());
        img.dispose();
      });
    }
  }, skip: output.isEmpty);
}
