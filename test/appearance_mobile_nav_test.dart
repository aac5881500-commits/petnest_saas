import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/appearance_category_bar.dart';

void main() {
  for (final width in <double>[320, 390, 500]) {
    for (final scale in <double>[1, 2]) {
      testWidgets('compact categories selectable at $width / $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        int selected = AppearanceCategories.brand;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: AppearanceCategoryMobileNav(
                        selected: selected,
                        onSelected: (value) => setState(() => selected = value),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final picker = find.byKey(
          const ValueKey<String>('appearance-mobile-category-picker'),
        );
        expect(tester.getSize(picker).height, lessThanOrEqualTo(90));
        expect(tester.getSize(picker).height, greaterThanOrEqualTo(48));
        for (final item in AppearanceCategories.all) {
          await tester.tap(picker);
          await tester.pumpAndSettle();
          final option = find.text(item.shortLabel).last;
          await tester.ensureVisible(option);
          await tester.pumpAndSettle();
          await tester.tap(option);
          await tester.pumpAndSettle();
          expect(selected, item.id);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
