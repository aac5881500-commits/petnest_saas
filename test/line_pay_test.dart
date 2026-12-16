import 'package:petnest_saas/core/models/payment_model.dart';
import 'package:petnest_saas/core/models/create_payment_result_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/payment_gateway_status.dart';
import 'package:petnest_saas/core/models/create_payment_request_model.dart';
import 'package:petnest_saas/core/models/platform_payment_setting_model.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/services/shop_payment_setting_mapper.dart';
import 'package:petnest_saas/core/services/payment_resolver.dart';
import 'package:petnest_saas/features/shop/pages/shop_line_pay_setting_page.dart';
import 'package:petnest_saas/features/payment/widgets/line_pay_payment_view.dart';

Map<String, dynamic> shop({
  String status = 'approved',
  bool enabled = true,
  bool suspended = false,
}) => {
  'linePaySetting': {
    'reviewStatus': status,
    'enabled': enabled,
    'platformSuspended': suspended,
    'environment': 'sandbox',
  },
};
void main() {
  test('測試交易有環境標示，待確認的LINE Pay仍可開啟狀態頁', () {
    final payment = PaymentModel.fromMap(
      id: 'p',
      data: {
        'gateway': 'line_pay',
        'environment': 'sandbox',
        'gatewayTradeNo': '2023042201206549310',
      },
    );
    expect(payment.isTestPayment, isTrue);
    expect(payment.gatewayTradeNo, '2023042201206549310');
    final result = CreatePaymentResultModel.fromMap({
      'success': true,
      'paymentId': 'lp_test',
      'paymentMethod': 'line_pay',
      'status': 'processing',
      'amount': 100,
    });
    expect(result.hasPaymentPage, isTrue);
    expect(result.hasPaymentUrl, isFalse);
  });

  test('LINE Pay核准與營運開啟均必須，不依賴綠界核准', () {
    for (final data in [
      shop(status: 'pending'),
      shop(status: 'rejected'),
      shop(enabled: false),
      shop(suspended: true),
      <String, dynamic>{},
    ]) {
      expect(
        ShopPaymentMethods.effectiveMethodIds(shopData: data),
        isNot(contains('line_pay')),
      );
    }
    final setting = ShopPaymentSettingMapper.fromShop(
      shopId: 'S',
      shop: shop(),
    );
    final platform = PlatformPaymentSettingModel.fromMap({
      'enabled': true,
      'ecpayEnabled': false,
    });
    expect(
      PaymentResolver.resolveAvailableMethods(
        setting: setting,
        amountType: 'full',
        platformSetting: platform,
      ),
      ['cash', 'line_pay'],
    );
    expect(
      PaymentResolver.resolveAvailableMethods(
        setting: setting,
        amountType: 'full',
        platformSetting: platform.copyWith(linePayEnabled: false),
      ),
      ['cash'],
    );
    expect(
      PaymentResolver.canCreateOnlinePayment(
        setting: setting,
        amountType: 'full',
        platformSetting: platform,
      ),
      isTrue,
    );
    expect(ShopPaymentMethods.isAdminCreateSelectable('line_pay'), isFalse);
    expect(ShopPaymentMethods.isSettlementTopUpMethod('line_pay'), isTrue);
  });
  test('LINE Pay建立付款參數不含卡片或密鑰', () {
    const request = CreatePaymentRequestModel(
      shopId: 'S',
      bookingId: 'B',
      paymentMethod: 'line_pay',
      amountType: 'full',
      amount: 100,
      requestId: 'R',
    );
    expect(request.isValid, isTrue);
    final keys = request.toCallableMap().keys.join(',');
    expect(
      keys,
      isNot(matches(RegExp('card|secret|channel', caseSensitive: false))),
    );
    expect(PaymentMethodType.onlineMethods, contains('line_pay'));
  });
  testWidgets('店主可填自己的資料送審，提交後密鑰不再顯示；未核准沒有收款開關', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic> current = {
      'reviewStatus': 'not_configured',
      'environment': 'sandbox',
    };
    Map<String, dynamic>? submitted;
    Future<Map<String, dynamic>> invoke(
      String method,
      Map<String, dynamic> data,
    ) async {
      if (method == 'submitLinePaySetting') {
        submitted = Map.of(data);
        current = {
          'reviewStatus': 'pending',
          'environment': 'sandbox',
          'merchantName': 'QA Shop',
        };
        return {'success': true};
      }
      return current;
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShopLinePaySettingPage(shopId: 'OWN_SHOP', invoke: invoke),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'LINE Pay 商店名稱'),
      'QA Shop',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Channel ID'),
      '12345',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Channel Secret'),
      'owner-secret-only-test',
    );
    final button = find.text('送出平台審核');
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(submitted?['shopId'], 'OWN_SHOP');
    expect(submitted?['environment'], 'sandbox');
    expect(submitted?['channelSecret'], 'owner-secret-only-test');
    expect(find.widgetWithText(TextFormField, 'Channel Secret'), findsNothing);
    expect(find.text('待平台審核'), findsOneWidget);
  });
  testWidgets('LINE Pay付款介面只有官方跳轉和查詢，沒有卡片輸入欄位', (tester) async {
    var refreshed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinePayPaymentView(
            paymentUrl:
                'https://sandbox-web-pay.line.me/web/payment/wait?test=1',
            onRefresh: () => refreshed = true,
          ),
        ),
      ),
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.text('開啟 LINE Pay'), findsOneWidget);
    expect(find.textContaining('測試環境'), findsOneWidget);
    await tester.tap(find.text('重新查詢付款'));
    expect(refreshed, isTrue);
    expect(
      LinePayPaymentView.isAllowedUrl('https://evil.example/pay'),
      isFalse,
    );
    expect(
      LinePayPaymentView.isAllowedUrl('http://web-pay.line.me/pay'),
      isFalse,
    );
    expect(
      LinePayPaymentView.isAllowedUrl('https://web-pay.line.me/pay'),
      isTrue,
    );
  });
}
