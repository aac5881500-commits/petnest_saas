// 檔案名稱：test/booking_payment_status_test.dart
// 功能說明：住宿／安親共用付款狀態：訂金確認 fallback、安親付款期限顯示

import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daycare_settings_model.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

void main() {
  test(
    'cancellation keeps a contact entry after payment evidence or confirmation',
    () {
      for (final evidence in <Map<String, dynamic>>[
        {'depositStatus': 'pending_review'},
        {'depositStatus': 'confirmed'},
        {'depositPaid': true},
        {'paidAmount': 500},
        {'paymentPaidAmount': 500},
        {'depositSubmittedAt': DateTime(2026, 12, 5)},
        {
          'depositStatus': 'unpaid',
          'paymentProofs': [
            {'status': 'rejected'},
          ],
        },
        {'transferImageUrl': 'https://example.test/proof.jpg'},
      ]) {
        final data = {'status': 'pending', ...evidence};
        final view = BookingDetailViewData.fromBooking(
          data: data,
          docId: 'test',
        );
        expect(view.canCancel, isFalse);
        expect(view.showCancellationEntry, isTrue);
        expect(view.contactShopInsteadOfCancel, isTrue);
      }
      final view = BookingDetailViewData.fromBooking(
        data: {'status': 'pending', 'depositStatus': 'unpaid'},
        docId: 'test',
      );
      expect(view.canCancel, isTrue);
      expect(view.contactShopInsteadOfCancel, isFalse);
    },
  );

  test('payment under review hides the expired initial deadline', () {
    final data = {
      'status': 'pending',
      'depositStatus': 'pending_review',
      'depositAmount': 500,
      'depositExpireAt': DateTime(2020),
    };
    expect(BookingPaymentStatus.showPaymentDeadline(data), isFalse);
    expect(BookingPaymentStatus.isDeadlineOverdue(data), isFalse);
  });

  test('初次付款期限在全額或訂金已入帳後隱藏，相容未同步的舊訂金旗標', () {
    final data = <String, dynamic>{
      'status': 'confirmed',
      'totalPrice': 3600,
      'depositAmount': 3600,
      'payAmountType': 'full',
      'paidAmount': 3600,
      'depositPaid': false,
      'depositExpireAt': DateTime(2026, 11, 25),
    };
    expect(BookingPaymentStatus.showPaymentDeadline(data), isFalse);
    expect(BookingPaymentStatus.isDeadlineOverdue(data), isFalse);
    data['paidAmount'] = 1000;
    expect(BookingPaymentStatus.showPaymentDeadline(data), isTrue);
    data['payAmountType'] = 'deposit';
    data['depositAmount'] = 1000;
    expect(BookingPaymentStatus.showPaymentDeadline(data), isFalse);
    data['paidAmount'] = 999;
    expect(BookingPaymentStatus.showPaymentDeadline(data), isTrue);
  });
  test('入住及終止訂單不顯示舊付款期限，未付清的結算不沿用初次期限', () {
    for (final status in [
      'checked_in',
      'checked_out',
      'completed',
      'cancelled',
    ]) {
      expect(
        BookingPaymentStatus.showPaymentDeadline({
          'status': status,
          'totalPrice': 3600,
          'depositAmount': 360,
          'paidAmount': 0,
          'depositExpireAt': DateTime(2026, 11, 25),
        }),
        isFalse,
      );
    }
  });

  test('住宿訂單區分待付訂金、審核中與入帳後待接單', () {
    final data = <String, dynamic>{
      'bookingKind': 'accommodation',
      'status': 'pending_confirmation',
      'paymentMethod': 'bank_transfer',
      'totalPrice': 2000,
      'depositAmount': 500,
    };
    BookingDetailViewData view() =>
        BookingDetailViewData.fromBooking(data: data, docId: 'stay');

    expect(view().statusTitle, '等待付款');
    expect(view().nextStepHint, contains('訂金 NT\$500'));

    data['depositStatus'] = 'pending_review';
    expect(view().statusTitle, '付款資料審核中');
    expect(view().paymentProgressSubtitle, contains('待店家確認'));

    data['depositStatus'] = 'confirmed';
    expect(view().statusTitle, '等待店家確認');
    expect(view().nextStepHint, contains('訂金已入帳'));

    data.remove('depositStatus');
    data['depositAmount'] = 0;
    expect(view().statusTitle, '等待店家確認');
  });

  test('已確認訂金但 paidAmount 缺漏時，已付金額至少為訂金', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingKind': 'daycare',
      'totalPrice': 400,
      'paidAmount': 0,
      'depositAmount': 200,
      'depositPaid': true,
      'depositStatus': 'confirmed',
      'status': 'confirmed',
    };
    expect(BookingPaymentStatus.resolvePaid(data), 200);
    final BookingDetailViewData view = BookingDetailViewData.fromBooking(
      data: data,
      docId: 'id',
    );
    expect(view.paidAmount, 200);
    expect(view.remainingAmount, 200);
    expect(view.paymentStatusLabel, '訂金已付');
    expect(view.depositRequirementComplete, isTrue);
    expect(view.statusTitle, '訂金已確認');
    expect(view.nextStepHint, '已付訂金 NT\$200／尚餘 NT\$200');
    expect(BookingPaymentStatus.latestOrderStatusLabel(data), '訂金已確認');
    expect(
      BookingPaymentStatus.depositPaidSummary(data),
      '已付訂金 NT\$200／尚餘 NT\$200',
    );
  });

  test('安親不收訂金不顯示付款期限', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingKind': 'daycare',
      'daycareDepositType': DaycareDepositTypes.none,
      'depositAmount': 0,
      'depositExpireAt': DateTime(2026, 9, 8, 12),
    };
    expect(BookingPaymentStatus.showPaymentDeadline(data), isFalse);
  });

  test('安親固定訂金尚未付款時本次應付為訂金', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingKind': 'daycare',
      'daycareDepositType': DaycareDepositTypes.fixed,
      'totalPrice': 1000,
      'paidAmount': 0,
      'depositAmount': 500,
      'depositExpireAt': DateTime(2026, 9, 8, 12),
    };
    expect(BookingPaymentStatus.resolveDueNow(data), 500);
    expect(BookingPaymentStatus.showPaymentDeadline(data), isTrue);
    final BookingDetailViewData view = BookingDetailViewData.fromBooking(
      data: data,
      docId: 'id',
    );
    expect(view.showDepositDue, isTrue);
    expect(view.dueNowAmount, 500);
  });

  test('安親不收訂金本次應付為 0 且不顯示期限', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingKind': 'daycare',
      'daycareDepositType': DaycareDepositTypes.none,
      'totalPrice': 1000,
      'paidAmount': 0,
      'depositAmount': 0,
    };
    expect(BookingPaymentStatus.resolveDueNow(data), 0);
    expect(BookingPaymentStatus.showPaymentDeadline(data), isFalse);
  });

  test('舊 staff_decide 設定讀成不收訂金', () {
    final DaycareSettingsModel settings = DaycareSettingsModel.fromMap(
      const <String, dynamic>{'depositType': 'staff_decide'},
    );
    expect(settings.depositType, DaycareDepositTypes.none);
  });

  test('住宿未確認訂金時最新訂單仍顯示需支付訂金', () {
    expect(
      BookingPaymentStatus.latestOrderStatusLabel(<String, dynamic>{
        'status': 'pending',
        'depositAmount': 500,
        'depositPaid': false,
      }),
      '需支付訂金',
    );
    expect(
      BookingPaymentStatus.latestOrderStatusLabel(<String, dynamic>{
        'status': 'confirmed',
        'depositPaid': true,
        'depositStatus': 'confirmed',
        'depositAmount': 500,
        'bookingKind': 'accommodation',
      }),
      '已確認',
    );
  });

  test('客戶可變更付款的狀態限制', () {
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'pending',
        'depositStatus': 'unpaid',
        'totalPrice': 1000,
        'paidAmount': 0,
      }),
      isTrue,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'confirmed',
        'depositStatus': 'pending_review',
        'totalPrice': 1000,
        'paidAmount': 0,
      }),
      isTrue,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'pending',
        'depositPaid': true,
        'depositStatus': 'confirmed',
        'totalPrice': 1000,
        'paidAmount': 200,
      }),
      isFalse,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'checked_in',
        'depositStatus': 'unpaid',
        'totalPrice': 1000,
        'paidAmount': 0,
      }),
      isFalse,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'completed',
        'depositStatus': 'unpaid',
        'totalPrice': 1000,
        'paidAmount': 0,
      }),
      isFalse,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'cancelled',
        'depositStatus': 'unpaid',
        'totalPrice': 1000,
        'paidAmount': 0,
      }),
      isFalse,
    );
    expect(
      BookingPaymentStatus.canChangePaymentChoice(<String, dynamic>{
        'status': 'confirmed',
        'depositStatus': 'unpaid',
        'totalPrice': 1000,
        'paidAmount': 1000,
      }),
      isFalse,
    );
  });

  test('一次付清時本次應付為尚餘全額，且不覆寫付款期限', () {
    final DateTime expire = DateTime(2026, 9, 8, 12);
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingKind': 'daycare',
      'status': 'pending',
      'totalPrice': 1000,
      'paidAmount': 0,
      'depositAmount': 300,
      'payAmountType': 'full',
      'depositExpireAt': expire,
    };
    expect(BookingPaymentStatus.resolveDueNow(data), 1000);
    expect(data['depositExpireAt'], expire);
    data['payAmountType'] = 'deposit';
    expect(BookingPaymentStatus.resolveDueNow(data), 300);
    expect(data['depositExpireAt'], expire);
  });

  test('客戶選全額時店主確認文案與金額是全額，不是訂金', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'status': 'pending',
      'payAmountType': 'full',
      'totalPayableAmount': 4200,
      'totalPrice': 5000,
      'depositAmount': 1500,
      'paidAmount': 0,
      'paymentMethod': 'transfer',
    };
    final InitialPaymentChoice choice =
        BookingPaymentStatus.initialPaymentChoice(data);
    expect(choice.purpose, 'full');
    expect(choice.typeLabel, '全額付款');
    expect(choice.confirmButtonLabel, '確認全額入帳');
    expect(choice.amount, 4200);
    expect(BookingPaymentStatus.needsInitialPaymentConfirm(data), isTrue);
    expect(choice.confirmLines('銀行轉帳'), <String>[
      '付款方式：銀行轉帳',
      '付款類型：全額付款',
      '本次確認金額：NT\$ 4200',
    ]);
  });

  test('客戶選訂金時店主確認文案維持訂金', () {
    final InitialPaymentChoice choice =
        BookingPaymentStatus.initialPaymentChoice(<String, dynamic>{
          'status': 'pending',
          'payAmountType': 'deposit',
          'totalPrice': 5000,
          'depositAmount': 1500,
          'paidAmount': 0,
        });
    expect(choice.purpose, 'deposit');
    expect(choice.typeLabel, '訂金');
    expect(choice.confirmButtonLabel, '確認訂金入帳');
    expect(choice.amount, 1500);
  });

  test('全額銀行轉帳應轉金額用最終應付，不用原價', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'status': 'pending',
      'paymentMethod': 'transfer',
      'payAmountType': 'full',
      'originalTotal': 5000,
      'discountAmount': 500,
      'pointAmount': 500,
      'totalPrice': 4000,
      'depositAmount': 1500,
      'paidAmount': 0,
    };
    expect(BookingPaymentStatus.resolveDueNow(data), 4000);
    expect(BookingPaymentStatus.initialPaymentChoice(data).amount, 4000);
    expect(BookingPaymentStatus.initialPaymentChoice(data).purpose, 'full');
    data['payAmountType'] = 'deposit';
    expect(BookingPaymentStatus.resolveDueNow(data), 1500);
    expect(BookingPaymentStatus.initialPaymentChoice(data).purpose, 'deposit');
  });

  test('舊訂單沒有付款目的時維持訂金，不依金額猜全額', () {
    final Map<String, dynamic> data = <String, dynamic>{
      'status': 'pending',
      'totalPrice': 5000,
      'depositAmount': 1500,
      'paidAmount': 0,
    };
    expect(BookingPaymentStatus.resolvePayAmountType(data), 'deposit');
    expect(
      BookingPaymentStatus.initialPaymentChoice(data).confirmButtonLabel,
      '確認訂金入帳',
    );
    expect(BookingPaymentStatus.needsInitialPaymentConfirm(data), isTrue);
    data['totalPrice'] = 1500;
    expect(BookingPaymentStatus.resolvePayAmountType(data), 'deposit');
  });
}
