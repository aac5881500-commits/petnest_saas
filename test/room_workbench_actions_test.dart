import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/room/widgets/workbench_views.dart';

void main() {
  for (final width in [320.0, 480.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'fixed settings remain reachable at $width / $scale across views',
        (tester) async {
          tester.view.physicalSize = Size(width, 700);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          Offset? anchor;
          for (final view in WorkbenchView.values) {
            var cameraOpened = false;
            WorkbenchView? changed;
            await tester.pumpWidget(
              MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                        child: RoomWorkbenchActions(
                          onCamera: () => cameraOpened = true,
                          settings: WorkbenchSettingsMenu(
                            selected: view,
                            compact: true,
                            onChanged: (value) => changed = value,
                            onHousekeeping: () {},
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          children: [
                            SizedBox(height: 2000, child: Text(view.label)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final settings = find.text('檢視設定');
            final position = tester.getCenter(settings);
            anchor ??= position;
            expect(position, anchor);
            expect(position.dx, lessThan(width));
            await tester.drag(find.byType(ListView), const Offset(0, -300));
            await tester.pumpAndSettle();
            expect(tester.getCenter(settings), position);
            await tester.tap(find.byTooltip('攝影機分享申請'));
            expect(cameraOpened, isTrue);
            await tester.tap(settings);
            await tester.pumpAndSettle();
            await tester.tap(
              find.widgetWithText(CheckedPopupMenuItem<String>, '房況時間表'),
            );
            await tester.pumpAndSettle();
            expect(changed, WorkbenchView.timeline);
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
}
