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
      final note = find.byType(TextField).at(2);
      await tester.ensureVisible(note);
      await tester.enterText(note, '手機草稿');
      await tester.pump();
      await tester.ensureVisible(find.text('本機選擇照片'));
      await tester.tap(find.text('本機選擇照片'));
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
      expect(find.text('手機草稿'), findsOneWidget);
    },
  );
}
