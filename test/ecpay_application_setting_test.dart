import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/ecpay_application_methods.dart';
import 'package:petnest_saas/core/services/shop_payment_setting_mapper.dart';
import 'package:petnest_saas/core/services/payment_resolver.dart';
import 'package:petnest_saas/core/models/platform_payment_setting_model.dart';

Map<String, dynamic> shop({
  String status = 'approved',
  String environment = 'test',
  bool enabled = true,
  bool operation = true,
  bool suspended = false,
}) => {
  'paymentSetting': {
    'reviewStatus': status,
    'enabled': enabled,
    'environment': environment,
    'platformSuspended': suspended,
    'enabledMethods': {'creditCard': true, 'atm': true, 'cvsCode': false},
    'operationSettings': {
      'ecpayEnabled': operation,
      'creditCardEnabled': true,
      'atmEnabled': false,
      'cvsCodeEnabled': true,
    },
  },
};
List<String> methods(Map<String, dynamic> data) =>
    PaymentResolver.resolveAvailableMethods(
      setting: ShopPaymentSettingMapper.fromShop(shopId: 'test', shop: data),
      amountType: 'full',
      platformSetting: PlatformPaymentSettingModel.fromMap({
        'enabled': true,
        'ecpayEnabled': true,
      }),
    );
void main() {
  testWidgets('首次設定三種申請方式皆可勾選；審核鎖定後不可修改', (tester) async {
    var credit = false, atm = false, cvs = false;
    var editable = true;
    Future<void> render() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EcpayApplicationMethods(
            editable: editable,
            creditCard: credit,
            atm: atm,
            cvs: cvs,
            onCreditCardChanged: (v) => credit = v,
            onAtmChanged: (v) => atm = v,
            onCvsChanged: (v) => cvs = v,
          ),
        ),
      ),
    );
    await render();
    await tester.tap(find.text('信用卡'));
    await tester.pump();
    expect(credit, isTrue);
    await tester.tap(find.text('ATM 虛擬帳號'));
    await tester.pump();
    expect(atm, isTrue);
    await tester.tap(find.text('超商代碼'));
    await tester.pump();
    expect(cvs, isTrue);
    editable = false;
    await render();
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .every((w) => w.onChanged == null),
      isTrue,
    );
    await tester.tap(find.text('信用卡'));
    expect(credit, isTrue);
  });
  test('核准測試環境只顯示核准且營運開啟的方式，不冒充正式環境', () {
    final setting = ShopPaymentSettingMapper.fromShop(
      shopId: 'test',
      shop: shop(),
    );
    expect(setting.productionEnabled, isFalse);
    expect(setting.testEnvironmentEnabled, isTrue);
    expect(methods(shop()), ['cash', 'credit_card']);
    expect(methods(shop(environment: 'production')), ['cash', 'credit_card']);
  });
  test('待審、退回、停用、未設定環境與營運關閉均不開放線上付款', () {
    for (final data in [
      shop(status: 'pending'),
      shop(status: 'rejected'),
      shop(enabled: false),
      shop(operation: false),
      shop(suspended: true),
      shop(environment: ''),
      <String, dynamic>{},
    ]) {
      expect(methods(data).where((m) => m != 'cash'), isEmpty);
    }
  });
  test('平台與後端共用 enabled/paymentEnabled，停用時不可付款', () {
    final setting = ShopPaymentSettingMapper.fromShop(
      shopId: 'test',
      shop: shop(),
    );
    for (final data in [
      <String, dynamic>{'enabled': false, 'onlinePaymentEnabled': true},
      <String, dynamic>{'paymentEnabled': false},
      <String, dynamic>{},
    ]) {
      expect(
        PaymentResolver.resolveAvailableMethods(
          setting: setting,
          amountType: 'full',
          platformSetting: PlatformPaymentSettingModel.fromMap(data),
        ),
        ['cash'],
      );
    }
  });
}
