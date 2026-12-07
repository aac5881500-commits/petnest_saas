import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_stay_info.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:petnest_saas/features/room/widgets/daily_care_record_editor.dart';

void main() {
  testWidgets(
    'mobile preview opens separately with draft photos and returning preserves form',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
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
              recordDate: DateTime(2026, 12, 1),
              sessionIndex: 0,
              sessionName: '第1場',
              enabledFields: const ['water', 'generalNote'],
              customFields: const [],
              photoEnabled: true,
              showTaskSummary: false,
              initialSetting: const DailyCareSettingModel(),
              initialStay: const DailyCareStayInfo(
                roomName: 'A1',
                pets: [DailyCareStayPet(name: '小米', photoUrl: '')],
              ),
              photosOverride: Stream.value([]),
              pickPhotoOverride: () async => bytes,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final note = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            (widget.decoration?.hintText?.startsWith('例如：今天') ?? false),
      );
      await tester.scrollUntilVisible(
        note,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(note, '手機草稿');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('本機選擇照片'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('本機選擇照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('套用照片編排'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyCareJournalRenderer), findsNothing);
      final preview = find.byKey(const ValueKey('open-mobile-care-preview'));
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      await tester.tap(preview);
      await tester.pumpAndSettle();
      final renderer = tester.widget<DailyCareJournalRenderer>(
        find.byType(DailyCareJournalRenderer),
      );
      expect(renderer.photos.single.localBytes, same(bytes));
      expect(renderer.record!.values['generalNote'], '手機草稿');
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(DailyCareJournalRenderer), findsNothing);
      await tester.scrollUntilVisible(
        note,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('手機草稿'), findsOneWidget);
    },
  );
  for (final dialog in [false, true]) {
    testWidgets(
      'activity stays visible and overview is last in ${dialog ? 'dialog' : 'page'} editor',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Widget editor() => DailyCareRecordEditor(
          shopId: 's',
          bookingId: 'b',
          roomId: 'r',
          roomName: 'A1',
          recordDate: DateTime(2026, 12, 1),
          sessionIndex: 0,
          sessionName: '第1場',
          enabledFields: const [
            'water',
            'wandToy',
            'scratchBoard',
            'jumpPlatform',
            'toyBall',
            'catHouse',
            'catnip',
            'silverVine',
            'catGrass',
            'generalNote',
          ],
          customFields: const [
            DailyCareCustomField(
              id: 'custom-other',
              label: '其他觀察',
              category: 'other',
              inputType: 'text',
            ),
          ],
          photoEnabled: true,
          showTaskSummary: false,
          initialSetting: const DailyCareSettingModel(),
          initialStay: const DailyCareStayInfo(
            roomName: 'A1',
            pets: [DailyCareStayPet(name: '小米', photoUrl: '')],
          ),
          photosOverride: Stream.value([]),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: dialog
                  ? Builder(
                      builder: (context) => TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            child: SizedBox(height: 700, child: editor()),
                          ),
                        ),
                        child: const Text('開啟填寫'),
                      ),
                    )
                  : editor(),
            ),
          ),
        );
        if (dialog) {
          await tester.tap(find.text('開啟填寫'));
        }
        await tester.pumpAndSettle();
        expect(find.byType(ExpansionTile), findsNothing);
        Future<double> reach(String text) async {
          await tester.scrollUntilVisible(
            find.text(text),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          return tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position
                  .pixels +
              tester.getTopLeft(find.text(text)).dy;
        }

        final activity = await reach('活動與玩樂');
        expect(find.text('逗貓棒'), findsOneWidget);
        final relax = await reach('放鬆與用品');
        expect(find.text('貓草'), findsOneWidget);
        await reach('其他觀察');
        final photos = await reach('照護照片');
        final note = await reach('今日概況');
        expect(activity, lessThan(relax));
        expect(relax, lessThan(photos));
        expect(photos, lessThan(note));
        expect(find.text('今日概況').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
