import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/medication/care_opening_notice.dart';

void main() {
  testWidgets(
    'shows opening time clearly in Taipei and preserves visible arrangement',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Text('原訂 12/01 09:30 · 小米 · 口服藥'),
                CareOpeningNotice(
                  opensAt: DateTime.utc(2026, 12, 1, 0, 30),
                  locked: true,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('尚未開放填寫'), findsOneWidget);
      expect(find.text('12/01 08:30 開放（台灣時間）'), findsOneWidget);
      expect(find.textContaining('不用重新進入'), findsOneWidget);
      expect(find.textContaining('小米'), findsOneWidget);
    },
  );
  testWidgets(
    'open form automatically switches its notice and result control at boundary',
    (tester) async {
      var now = DateTime.utc(2026, 12, 1, 0, 29, 59);
      final clock = CareOpeningClock(
        opensAt: now.add(const Duration(seconds: 1)),
        now: () => now,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: clock,
              builder: (_, __) => Column(
                children: [
                  CareOpeningNotice(
                    opensAt: clock.opensAt,
                    locked: !clock.isOpen,
                  ),
                  FilledButton(
                    onPressed: clock.isOpen ? () {} : null,
                    child: const Text('儲存結果'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('已開放填寫'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      clock.dispose();
    },
  );
  testWidgets(
    'returning from background rechecks time and disposal cancels callback',
    (tester) async {
      var now = DateTime.utc(2026, 12, 1);
      var changes = 0;
      final clock = CareOpeningClock(
        opensAt: now.add(const Duration(hours: 1)),
        now: () => now,
      )..addListener(() => changes++);
      now = now.add(const Duration(hours: 2));
      clock.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(clock.isOpen, true);
      expect(changes, 1);
      clock.dispose();
      await tester.pump(const Duration(hours: 2));
      expect(changes, 1);
    },
  );
}
