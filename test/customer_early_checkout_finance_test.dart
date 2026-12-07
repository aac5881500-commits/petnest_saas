import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

void main() {
  Map<String, dynamic> order() => {
    'status': 'checked_out',
    'settlementConfirmed': true,
    'quotedTotalPrice': 2600,
    'totalPrice': 3600,
    'paidAmount': 3500,
    'depositAmount': 1160,
    'manualAdjust': 800,
    'manualAdjustReason': '測試',
    'medication': {'finalized': true, 'finalAmount': 200},
    'extraCharges': [
      {'id': 'medication', 'title': '用藥協助', 'amount': 200},
    ],
    'earlyCheckoutPreparedAt': '2026-12-05T14:59:00Z',
    'checkOutAt': '2026-12-05T15:02:00Z',
  };
  test('結算後店主實收取代舊訂金提示，明細與應收尾款一致', () {
    final view = BookingDetailViewData.fromBooking(data: order(), docId: 'b');
    expect(view.showDepositDue, false);
    expect(view.daycareDepositProgressLabel, contains('已併入結算'));
    expect(view.dueNowAmount, 100);
    final lines = view.feeLines;
    expect(
      lines
          .where((line) => !line.isTotal)
          .fold<int>(
            0,
            (sum, line) => sum + (line.isDiscount ? -line.amount : line.amount),
          ),
      3600,
    );
    expect(lines.last.amount, 3600);
    expect(
      lines.any((line) => line.label == '用藥協助' && line.amount == 200),
      true,
    );
    expect(view.earlyCheckoutLabel, '已提早退房');
  });
  test('處理中不顯示已退房；未結算已確認金額足夠也不再催原訂金', () {
    final data = order()
      ..remove('checkOutAt')
      ..['status'] = 'checked_in'
      ..['settlementConfirmed'] = false;
    final view = BookingDetailViewData.fromBooking(data: data, docId: 'b');
    expect(view.earlyCheckoutLabel, '提早退房處理中');
    expect(view.showDepositDue, false);
    expect(view.daycareDepositProgressLabel, contains('已收款'));
  });
  test('未付款訂單仍需訂金，一般訂單不標提早退房', () {
    final view = BookingDetailViewData.fromBooking(
      data: {'status': 'pending', 'depositAmount': 1160, 'paidAmount': 0},
      docId: 'b',
    );
    expect(view.showDepositDue, true);
    expect(view.hasEarlyCheckout, false);
  });
}
