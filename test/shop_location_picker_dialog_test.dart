import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/shop_location_picker_dialog.dart';

void main() {
  for (final size in [const Size(390, 640), const Size(500, 500)]) {
    testWidgets('close control stays visible and dismisses at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ShopLocationPickerDialog(
                    addressLookup: (_) async => null,
                    address: '新竹縣竹北市測試路0號（非實際營業場所，請勿到訪）',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final close = find.byKey(const Key('close-location-picker'));
      final rect = tester.getRect(close);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(size.width));
      expect(rect.bottom, lessThan(size.height));
      expect(tester.takeException(), isNull);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(ShopLocationPickerDialog), findsNothing);
    });
  }
}
