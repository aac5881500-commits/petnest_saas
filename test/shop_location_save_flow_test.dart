import 'dart:async';
import 'package:petnest_saas/core/presentation/shop_location_save_error.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/features/shop/widgets/shop_location_picker_dialog.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    Future<void> Function(ShopMapLocation) save,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<ShopMapLocation>(
                context: context,
                barrierDismissible: false,
                builder: (_) => ShopLocationPickerDialog(
                  address: '店家地址',
                  addressLookup: (_) async => null,
                  onSave: save,
                  mapBuilder: (pick) => TextButton(
                    onPressed: () => pick(const ShopMapLocation(25, 121)),
                    child: const Text('pick'),
                  ),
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
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'missing service error is readable and retains selected location',
    (tester) async {
      await open(
        tester,
        (_) async =>
            throw StateError(shopLocationSaveError('internal', 'internal')),
      );
      await tester.tap(find.text('確認並儲存'));
      await tester.pumpAndSettle();
      expect(find.textContaining('服務已部署'), findsOneWidget);
      expect(find.text('internal'), findsNothing);
      expect(find.text('25.000000, 121.000000'), findsOneWidget);
      expect(find.byType(ShopLocationPickerDialog), findsOneWidget);
    },
  );
  testWidgets('save stays open until success and blocks duplicate submission', (
    tester,
  ) async {
    final pending = Completer<void>();
    var calls = 0;
    await open(tester, (point) {
      calls++;
      expect(point.latitude, 25);
      return pending.future;
    });
    await tester.tap(find.text('確認並儲存'));
    await tester.pump();
    expect(find.byType(ShopLocationPickerDialog), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('close-location-picker')))
          .onPressed,
      isNull,
    );
    expect(calls, 1);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ShopLocationPickerDialog), findsNothing);
  });
  testWidgets('save error retains point and can retry', (tester) async {
    var calls = 0;
    await open(tester, (_) async {
      calls++;
      if (calls == 1) throw StateError('測試儲存失敗');
    });
    await tester.tap(find.text('確認並儲存'));
    await tester.pumpAndSettle();
    expect(find.text('測試儲存失敗'), findsOneWidget);
    expect(find.text('25.000000, 121.000000'), findsOneWidget);
    await tester.tap(find.text('確認並儲存'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(ShopLocationPickerDialog), findsNothing);
  });
  testWidgets('cancel does not save a selected point', (tester) async {
    var calls = 0;
    await open(tester, (_) async {
      calls++;
    });
    await tester.tap(find.byKey(const Key('close-location-picker')));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(ShopLocationPickerDialog), findsNothing);
  });
}
