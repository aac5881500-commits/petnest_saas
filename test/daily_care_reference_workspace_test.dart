import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/models/daily_care_stay_info.dart';
import 'package:petnest_saas/core/services/daily_care_setting_service.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:petnest_saas/core/widgets/daily_care_reference_report.dart';
import 'package:petnest_saas/features/shop/pages/daily_care_setting_page.dart';
import 'package:petnest_saas/features/shop/widgets/daily_care_full_journal_preview.dart';

const initial = DailyCareSettingModel(
  enabled: true,
  sessionCount: 3,
  sessionLabels: ['第一場', '第二場', '第三場'],
);
Future<void> pumpWorkspace(
  WidgetTester tester,
  Size size, {
  Future<void> Function({
    required DailyCareSettingModel setting,
    required int? expectedRevision,
    required DailyCareSettingSection section,
  })?
  save,
  GlobalKey? capture,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final page = DailyCareSettingPage(
    shopId: 'fixture',
    initialSetting: initial,
    shopData: const {'name': '本店回報示範', 'daycareEnabled': true},
    showTaskCenterButton: false,
    saveOverride:
        save ??
        ({
          required setting,
          required expectedRevision,
          required section,
        }) async {},
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'NotoSansTC'),
      home: capture == null ? page : RepaintBoundary(key: capture, child: page),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('外觀設定'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'desktop catalog has five actual layouts and preview stays on the same page',
    (tester) async {
      DailyCareSettingModel? saved;
      await pumpWorkspace(
        tester,
        const Size(1440, 1000),
        save:
            ({
              required setting,
              required expectedRevision,
              required section,
            }) async {
              saved = setting;
            },
      );
      for (final id in ['storybook', 'forest', 'magazine', 'bento', 'letter']) {
        expect(find.byKey(ValueKey('daily-care-preset-$id')), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('daily-care-preset-classic')),
        findsNothing,
      );
      expect(find.byType(DailyCarePreviewStatusBar), findsNothing);
      final button = find.byKey(
        const ValueKey('preview-daily-care-preset-letter'),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      final canvas = tester.widget<DailyCareFullJournalPreview>(
        find.byKey(const ValueKey('care-inline-canvas')),
      );
      expect(canvas.canvasOnly, true);
      expect(canvas.setting.journalTemplate, 'letter');
      await tester.tap(find.text('取消預覽'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DailyCareFullJournalPreview>(
              find.byKey(const ValueKey('care-inline-canvas')),
            )
            .setting
            .journalTemplate,
        '',
      );
      final apply = find.byKey(
        const ValueKey('apply-daily-care-preset-letter'),
      );
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      await tester.tap(find.text('確認儲存此分頁'));
      await tester.pumpAndSettle();
      expect(saved?.journalTemplate, 'letter');
      expect(saved?.enabledFields, initial.enabledFields);
      expect(saved?.sessionCount, 3);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    '320 mobile switches between catalog and inline preview without a route',
    (tester) async {
      await pumpWorkspace(tester, const Size(320, 850));
      final preview = find.byKey(
        const ValueKey('preview-daily-care-preset-storybook'),
      );
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('care-inline-canvas')), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byKey(const Key('care-mobile-templates')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('daily-care-preset-storybook')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'all five layouts display actual changed report values and never sample values',
    (tester) async {
      for (final preset in dailyCareAppearancePresets.take(5)) {
        final rec = DailyCareRecordModel(
          id: 'real',
          shopId: 's',
          bookingId: 'b',
          roomId: 'r',
          roomName: '實際房9',
          recordDate: DateTime(2026, 11, 28),
          sessionIndex: 0,
          sessionName: '實際場次',
          values: const {
            'temperature': 19,
            'humidity': 47,
            'water': '偏多',
            'generalNote': '這是實際填寫的備註XYZ',
          },
          petNotes: const {},
          photoCount: 0,
          createdAt: null,
          updatedAt: null,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DailyCareJournalRenderer(
                setting: preset.apply(initial),
                stay: const DailyCareStayInfo(
                  roomName: '實際房9',
                  pets: [DailyCareStayPet(name: '真實貓名字', photoUrl: '')],
                ),
                dateKeys: const ['2026/11/28'],
                selectedDateKey: '2026/11/28',
                sessionTabs: const [],
                selectedSessionIndex: 0,
                record: rec,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final ref = tester.widget<DailyCareReferenceReport>(
          find.byType(DailyCareReferenceReport),
        );
        expect(ref.groups['environment']!.first.value, '19°C');
        expect(ref.groups['food']!.first.value, '偏多');
        expect(ref.groups['generalNote']!.first.value, '這是實際填寫的備註XYZ');
        expect(find.textContaining('28°C'), findsNothing);
        expect(find.textContaining('小米'), findsNothing);
        expect(ref.photos, isEmpty);
        expect(tester.takeException(), isNull);
      }
    },
  );
  final output = Platform.environment['PETNEST_CARE_WORKSPACE_CAPTURE'] ?? '';
  testWidgets('capture desktop and mobile settings workspace', (tester) async {
    for (final (family, path) in [
      ('NotoSansTC', 'assets/fonts/NotoSansTC-VariableFont_wght.ttf'),
      ('NotoSerifTC', 'assets/fonts/NotoSerifTC-VariableFont_wght.ttf'),
      ('KleeOne', 'assets/fonts/KleeOne-SemiBold.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(path));
      await loader.load();
    }
    for (final (id, size) in [
      ('desktop', const Size(1600, 1050)),
      ('mobile', const Size(390, 900)),
    ]) {
      final key = GlobalKey();
      await pumpWorkspace(tester, size, capture: key);
      if (id == 'desktop') {
        final preview = find.byKey(
          const ValueKey('preview-daily-care-preset-bento'),
        );
        await tester.ensureVisible(preview);
        await tester.pumpAndSettle();
        await tester.tap(preview);
        await tester.pumpAndSettle();
      }
      await tester.runAsync(() async {
        for (final p in [
          'assets/images/care_demo_rest_v2.png',
          'assets/images/care_demo_meal_v2.png',
          'assets/images/care_demo_play_v2.png',
          'assets/images/care_storybook_paper_v3.png',
          'assets/images/care_forest_paper_v3.png',
          'assets/images/care_bento_paper_v3.png',
          'assets/images/care_letter_paper_v3.png',
        ]) {
          await precacheImage(AssetImage(p), key.currentContext!);
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('$output-$id.png').writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
    }
  }, skip: output.isEmpty);
}
