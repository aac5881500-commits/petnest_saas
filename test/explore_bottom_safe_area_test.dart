import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/platform/widgets/dense_explore.dart';

void main() {
  for (final inset in [0.0, 34.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'bottom surface reaches edge with inset $inset scale $scale',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final hits = <String>[];
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  padding: EdgeInsets.only(top: 44, bottom: inset),
                  viewPadding: EdgeInsets.only(top: 44, bottom: inset),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: ExplorePageSafeArea(
                    desktop: false,
                    child: Column(
                      children: [
                        const Expanded(child: SizedBox.expand()),
                        DenseExploreNav(
                          selectedIndex: 2,
                          onExplore: () => hits.add('探索'),
                          onMap: () => hits.add('地圖'),
                          onFavorites: () => hits.add('收藏'),
                          onMember: () => hits.add('我的'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(
            tester
                .getRect(find.byKey(const ValueKey('explore-bottom-surface')))
                .bottom,
            844,
          );
          for (final label in ['探索', '地圖', '收藏', '我的']) {
            final target = find.byKey(ValueKey('explore-bottom-$label'));
            expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
            expect(tester.getRect(target).bottom, closeTo(844 - inset, .01));
            await tester.tap(target);
          }
          expect(hits, ['探索', '地圖', '收藏', '我的']);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
