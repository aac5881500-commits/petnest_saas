// 檔案名稱：lib/features/admin/widgets/admin_booking_detail_payment_aside.dart
// 功能說明：店主訂單詳細右欄／手機付款摘要：金額、方式、期限倒數、完整交易

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/daycare_payment_display.dart';
import 'package:petnest_saas/core/widgets/booking_payment_deadline_banner.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/features/admin/pages/admin_payment_center_page.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_layout.dart';

class AdminBookingDetailPaymentAside extends StatelessWidget {
  const AdminBookingDetailPaymentAside({
    super.key,
    required this.data,
    required this.bookingId,
    this.onViewTransactions,
    this.onConfirmDeposit,
    this.evidenceOnly = false,
    this.summaryOnly = false,
    this.embedded = false,
  });

  final Map<String, dynamic> data;
  final bool evidenceOnly;
  final bool summaryOnly, embedded;
  final String bookingId;
  final VoidCallback? onViewTransactions;
  final Future<void> Function()? onConfirmDeposit;

  @override
  Widget build(BuildContext context) {
    final ShopFrontendTheme theme = ShopFrontendTheme.of(context);
    final bool phone = AdminBookingDetailScope.of(context).isPhone;
    final int total = DaycarePaymentDisplay.resolveTotal(data);
    final int paid = BookingPaymentStatus.resolvePaid(data);
    final int remaining = BookingSettlementMath.remainingDue(data: data);
    final int refundDue = BookingSettlementMath.refundDue(data: data);
    final InitialPaymentChoice initial =
        BookingPaymentStatus.initialPaymentChoice(data);
    final bool depositPaid = BookingPaymentStatus.isDepositConfirmed(data);
    final bool overdue = BookingPaymentStatus.isDeadlineOverdue(data);
    final bool daycare = BookingPaymentStatus.isDaycare(data);
    final bool cleared =
        BookingSettlementMath.isOrderComplete(data) ||
        (!daycare &&
            !BookingSettlementMath.isSettlementConfirmed(data) &&
            remaining <= 0 &&
            refundDue <= 0 &&
            paid > 0 &&
            total > 0);
    final Color accent = remaining > 0
        ? (overdue ? ShopFrontendTheme.errorColor : theme.primaryColor)
        : ShopFrontendTheme.successColor;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (!evidenceOnly) ...[
          Text(
            '付款摘要',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: theme.titleColor,
            ),
          ),
          const SizedBox(height: 12),
          _money(theme, '應付總額', total, emphasize: true),
          if (!summaryOnly && (initial.amount > 0 || initial.settled))
            _money(
              theme,
              initial.settled ? initial.typeLabel : initial.dueLabel,
              initial.settled
                  ? (initial.isFull
                        ? total
                        : BookingPaymentStatus.resolveDepositAmount(data))
                  : initial.amount,
              color: initial.settled
                  ? ShopFrontendTheme.successColor
                  : theme.primaryColor,
            ),
          _money(theme, '已付款', paid, color: ShopFrontendTheme.successColor),
          _money(
            theme,
            summaryOnly
                ? (!initial.settled ? initial.dueLabel : '本次待收')
                : '尚需支付',
            BookingPaymentStatus.resolveDueNow(data),
            color: BookingPaymentStatus.resolveDueNow(data) > 0
                ? accent
                : theme.muted,
          ),
          if (summaryOnly &&
              total > paid + BookingPaymentStatus.resolveDueNow(data))
            _money(
              theme,
              '其餘未收（待結算）',
              total - paid - BookingPaymentStatus.resolveDueNow(data),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _pill(
                cleared
                    ? '已付清'
                    : (initial.isFull && initial.settled
                          ? '全額已付'
                          : (depositPaid ? '訂金已確認' : '尚未完成付款')),
                cleared || (initial.isFull && initial.settled)
                    ? ShopFrontendTheme.successColor
                    : ShopFrontendTheme.warningColor,
              ),
              _pill(
                DaycarePaymentDisplay.storedPaymentMethodLabel(
                  data['lastPaymentMethod'] ?? data['paymentMethod'],
                ),
                theme.muted,
              ),
            ],
          ),
          BookingPaymentDeadlineBanner(data: data),
        ],
        if (!summaryOnly) ...[
          if ((data['paymentMethod'] ?? '').toString() == 'transfer' &&
              (!evidenceOnly ||
                  BookingPaymentProof.last5Summary(
                    data,
                  ).isNotEmpty)) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              BookingPaymentProof.last5Summary(data).isEmpty
                  ? '尚無轉帳後五碼'
                  : '轉帳後五碼 ${BookingPaymentProof.last5Summary(data)}',
              style: TextStyle(
                color: BookingPaymentProof.last5Summary(data).isEmpty
                    ? ShopFrontendTheme.warningColor
                    : theme.titleColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (BookingPaymentProof.shouldShow(data))
            Align(
              alignment: Alignment.centerLeft,
              child: BookingPaymentProofButton(
                data: data,
                onConfirmDeposit: phone ? onConfirmDeposit : null,
              ),
            ),
          if (evidenceOnly ||
              !phone ||
              ShopPaymentMethods.hasThirdPartyGatewayTransaction(
                data,
              )) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed:
                    onViewTransactions ??
                    () {
                      final String shopId = (data['shopId'] ?? '').toString();
                      if (shopId.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('找不到店家資料')),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AdminPaymentCenterPage(
                            shopId: shopId,
                            bookingId: bookingId,
                            bookingCode: (data['bookingCode'] ?? '').toString(),
                          ),
                        ),
                      );
                    },
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('查看完整交易'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  foregroundColor: theme.onPrimaryColor,
                ),
              ),
            ),
          ],
        ],
      ],
    );
    return evidenceOnly || embedded
        ? content
        : AdminBookingDetailCard(child: content);
  }

  Widget _money(
    ShopFrontendTheme theme,
    String label,
    int amount, {
    bool emphasize = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: theme.muted, fontSize: 13),
            ),
          ),
          Text(
            'NT\$ $amount',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: emphasize ? 20 : 14,
              color: color ?? theme.titleColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
