import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/pages/shop_change_request_page.dart';

Widget page(String type) => MaterialApp(
  home: ShopChangeRequestPage(
    shopId: 'shop1',
    shopName: '測試店',
    currentPhone: '0300000000',
    currentAddress: '舊地址',
    currentCity: '新竹縣',
    currentDistrict: '竹北市',
    currentLicenseNumber: 'A1234567',
    currentTaxId: '12345678',
    currentLineUrl: '',
    currentIgUrl: '',
    currentFbUrl: '',
    initialRequestType: type,
  ),
);
void main() {
  testWidgets('電話申請不要求驗證器，空白不能送件', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page('phone'));
    await tester.pumpAndSettle();
    expect(find.text('新電話'), findsOneWidget);
    final button = find.text('送出申請');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('請填寫新資料與修改原因'), findsOneWidget);
    expect(find.textContaining('平台核准前'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('地址申請保留原縣市區域並可編輯新地址', (tester) async {
    await tester.binding.setSurfaceSize(const Size(920, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page('address'));
    await tester.pumpAndSettle();
    expect(find.text('新詳細地址'), findsOneWidget);
    expect(find.text('竹北市'), findsWidgets);
    expect(find.text('新縣市'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('申請頁沒有驗證器設定或二次驗證要求', (tester) async {
    await tester.pumpWidget(page('phone'));
    await tester.pumpAndSettle();
    expect(find.textContaining('雙重驗證'), findsNothing);
    expect(find.textContaining('驗證器'), findsNothing);
  });
}
