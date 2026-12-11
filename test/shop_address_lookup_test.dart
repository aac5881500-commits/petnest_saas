import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/core/services/shop_address_lookup.dart';
import 'package:petnest_saas/features/shop/widgets/shop_location_picker_dialog.dart';

void main() {
  test('normalize repeated district and build street fallback', () {
    expect(normalizeShopAddress('新竹縣新埔鎮新埔鎮育賢街55號'), '新竹縣新埔鎮育賢街55號');
    expect(shopStreetQuery('新竹縣新埔鎮新埔鎮育賢街55號'), '新埔鎮 育賢街');
  });
  test('full address timeout still attempts street lookup', () async {
    final queries = <String>[];
    final point = await lookupShopAddressCandidates('新竹縣新埔鎮育賢街55號', (
      query,
    ) async {
      queries.add(query);
      if (queries.length == 1) throw TimeoutException('offline');
      return const ShopMapLocation(24.829, 121.069);
    });
    expect(queries, ['新竹縣新埔鎮育賢街55號', '新埔鎮 育賢街']);
    expect(point?.latitude, 24.829);
  });
  test('failed requests are distinguished from a definite no-match', () async {
    await expectLater(
      lookupShopAddressCandidates(
        '新竹縣新埔鎮育賢街55號',
        (_) async => throw TimeoutException('offline'),
      ),
      throwsA(isA<TimeoutException>()),
    );
    expect(
      await lookupShopAddressCandidates('新竹縣新埔鎮育賢街55號', (_) async => null),
      isNull,
    );
  });
  testWidgets('lookup can retry in the same dialog after connection failure', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ShopLocationPickerDialog(
          address: '新竹縣新埔鎮育賢街55號',
          addressLookup: (_) async {
            calls++;
            if (calls == 1) throw TimeoutException('offline');
            return const ShopMapLocation(24.829, 121.069);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('地址查詢服務暫時無法連線，請稍後重新搜尋。'), findsOneWidget);
    await tester.tap(find.text('重新依地址定位'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.textContaining('已找到地址附近'), findsOneWidget);
    expect(find.text('尚未選取位置'), findsOneWidget);
  });
  testWidgets(
    'owner can enter a different street query without changing shop address',
    (tester) async {
      final queries = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ShopLocationPickerDialog(
            address: '原本店家地址',
            addressLookup: (query) async {
              queries.add(query);
              return null;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '新埔鎮 育賢街');
      await tester.tap(find.widgetWithText(FilledButton, '搜尋'));
      await tester.pumpAndSettle();
      expect(queries, ['原本店家地址', '新埔鎮 育賢街']);
      expect(find.textContaining('原本店家地址'), findsOneWidget);
      expect(find.textContaining('找不到符合位置'), findsOneWidget);
    },
  );
  test('reject invalid and out of region results; read longitude first', () {
    expect(
      parseShopAddressResult({
        'features': [
          {
            'geometry': {
              'coordinates': [121.06981, 24.8291673],
            },
          },
        ],
      })?.latitude,
      24.8291673,
    );
    expect(
      parseShopAddressResult({
        'features': [
          {
            'geometry': {
              'coordinates': [0, 0],
            },
          },
        ],
      }),
      isNull,
    );
    expect(parseShopAddressResult({'features': []}), isNull);
    expect(
      parseShopAddressResult({
        'features': [
          null,
          {
            'geometry': {
              'coordinates': [121],
            },
          },
        ],
      }),
      isNull,
    );
  });
  testWidgets(
    'lookup receives owner address and requires actual location selection',
    (tester) async {
      String? queried;
      final lookup = Completer<ShopMapLocation?>();
      await tester.pumpWidget(
        MaterialApp(
          home: ShopLocationPickerDialog(
            address: '新竹縣新埔鎮育賢街55號',
            addressLookup: (address) {
              queried = address;
              return lookup.future;
            },
          ),
        ),
      );
      expect(queried, '新竹縣新埔鎮育賢街55號');
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      lookup.complete(const ShopMapLocation(24.8291673, 121.06981));
      await tester.pumpAndSettle();
      expect(find.textContaining('可能僅到街道'), findsOneWidget);
      expect(find.text('尚未選取位置'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '確認並儲存'))
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets('saved coordinate skips network lookup', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ShopLocationPickerDialog(
          address: '地址',
          initialLocation: const ShopMapLocation(25, 121),
          addressLookup: (_) async {
            calls++;
            return null;
          },
        ),
      ),
    );
    expect(calls, 0);
    expect(find.text('25.000000, 121.000000'), findsOneWidget);
  });
  testWidgets('failed lookup leaves close control available', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ShopLocationPickerDialog(
          address: '地址',
          addressLookup: (_) async => throw StateError('offline'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('地址查詢服務暫時無法連線，請稍後重新搜尋。'), findsOneWidget);
    expect(find.byKey(const Key('close-location-picker')), findsOneWidget);
  });
}
