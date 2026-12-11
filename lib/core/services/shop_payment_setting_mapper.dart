// 將送審、審核與營運開關使用的店家文件轉為共用付款模型。
import '../models/payment_gateway_status.dart';
import '../models/payment_setting_model.dart';
import 'shop_payment_methods.dart';

abstract final class ShopPaymentSettingMapper {
  static PaymentSettingModel fromShop({
    required String shopId,
    required Map<String, dynamic> shop,
  }) {
    final setting = ShopPaymentMethods.mapOf(shop['paymentSetting']);
    final ops = ShopPaymentMethods.mapOf(setting['operationSettings']);
    final methods = ShopPaymentMethods.effectiveMethodIds(shopData: shop);
    final environment = (setting['environment'] ?? '').toString();
    return PaymentSettingModel.fromMap(
      shopId: shopId,
      data: {
        ...setting,
        'gateway': setting['provider'] ?? PaymentGateway.ecpay,
        'linePayEnabled': methods.contains(PaymentMethodType.linePay),
        'onlinePaymentEnabled':
            setting['enabled'] == true && ops['ecpayEnabled'] == true,
        'creditCardEnabled': methods.contains(PaymentMethodType.creditCard),
        'atmEnabled': methods.contains(PaymentMethodType.atm),
        'convenienceStoreCodeEnabled': methods.contains(
          PaymentMethodType.convenienceStoreCode,
        ),
        // 收款金額由訂單後端計算；住宿訂金開關不應關閉商城全額付款。
        'depositPaymentEnabled': ops['depositPaymentEnabled'] != false,
        'fullPaymentEnabled': ops['fullPaymentEnabled'] != false,
        'onSitePaymentEnabled': methods.contains(PaymentMethodType.cash),
        'productionEnabled': environment == 'production',
        'testEnvironmentEnabled': environment == 'test',
        'reviewMessage': setting['rejectionReason'] ?? '',
      },
    );
  }
}
