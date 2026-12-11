import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_service_options.dart';

void main() {
  testWidgets('service options reflow and remain tappable with enlarged text', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [320.0, 760.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      String? selected;
      final names = ['貓咪住宿', '貓咪安親', '狗狗旅店'];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: const TextScaler.linear(1.8),
              ),
              child: BookingServiceOptions(
                theme: HomeThemeModel.classicDefault,
                options: [
                  for (final name in names)
                    BookingServiceOption(
                      title: name,
                      subtitle: '選擇送達與接回時間，安排寵物的日常照護',
                      imageUrl: '',
                      fallbackIcon: Icons.pets_outlined,
                      onTap: () => selected = name,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      final tiles = find.byType(InkWell);
      final first = tester.getRect(tiles.at(0));
      final second = tester.getRect(tiles.at(1));
      final third = tester.getRect(tiles.at(2));
      if (width == 320) {
        expect(second.top, greaterThan(first.bottom));
        expect(second.left, first.left);
      } else {
        expect(first.top, second.top);
        expect(second.left, greaterThan(first.right));
        expect(
          third.top,
          width == 760 ? greaterThan(first.bottom) : equals(first.top),
        );
      }
      await tester.ensureVisible(find.text(names.last));
      await tester.tap(find.text(names.last));
      expect(selected, names.last);
      expect(tester.takeException(), isNull);
    }
  });
}
