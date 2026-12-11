import '../../../../core/widgets/booking_charge_summary.dart';
import 'booking_medication_charge_reconciliation.dart';

// 檔案名稱：lib/features/booking/widgets/booking_detail/booking_detail_finance_section.dart
// 功能說明：費用與付款：摘要、付款操作、明細展開、轉帳、付款紀錄、退房追加費用。

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:petnest_saas/core/models/payment_gateway_status.dart';
import 'package:petnest_saas/core/models/payment_model.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/payment_service.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/utils/safe_parse.dart';
import 'package:petnest_saas/core/widgets/booking_payment_deadline_banner.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_ui.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

class BookingDetailShopPaymentFlags {
  const BookingDetailShopPaymentFlags({
    required this.catalog,
    this.bookingAllowsOnlinePayment = true,
  });

  final ShopPaymentCatalog catalog;
  final bool bookingAllowsOnlinePayment;

  bool get canCreateOnlinePayment =>
      bookingAllowsOnlinePayment &&
      (catalog.isEnabled(PaymentMethodType.creditCard) ||
          catalog.isEnabled(PaymentMethodType.atm) ||
          catalog.isEnabled(PaymentMethodType.convenienceStoreCode) ||
          catalog.isEnabled(PaymentMethodType.linePay));

  bool get linePayEnabled => catalog.isEnabled(PaymentMethodType.linePay);

  bool get creditCardEnabled => catalog.isEnabled(PaymentMethodType.creditCard);

  bool get atmEnabled => catalog.isEnabled(PaymentMethodType.atm);

  bool get cvsEnabled =>
      catalog.isEnabled(PaymentMethodType.convenienceStoreCode);

  bool get bankTransferEnabled =>
      catalog.isEnabled(PaymentMethodType.bankTransfer);
}

class BookingDetailFinanceSection extends StatefulWidget {
  const BookingDetailFinanceSection({
    super.key,
    required this.view,
    required this.bookingId,
    required this.shopFlags,
    required this.last5Controller,
    required this.loading,
    required this.creatingPayment,
    required this.onUploadImage,
    required this.onSubmitDeposit,
    required this.onDeleteTransferImage,
    required this.onPayOnline,
    this.onChangePayment,
    this.paymentActionKey,
    this.hasPendingProof = false,
    this.selectedProofBytes,
    this.showFeeDetailsInitially = false,
    this.onOpenServices,
    this.onCancel,
  });

  final BookingDetailViewData view;
  final String bookingId;
  final BookingDetailShopPaymentFlags shopFlags;
  final TextEditingController last5Controller;
  final bool loading;
  final bool creatingPayment;
  final VoidCallback onUploadImage;
  final VoidCallback onSubmitDeposit;
  final void Function(String imageUrl) onDeleteTransferImage;
  final VoidCallback onPayOnline;
  final VoidCallback? onChangePayment;
  final Key? paymentActionKey;
  final bool hasPendingProof;
  final Uint8List? selectedProofBytes;
  final bool showFeeDetailsInitially;
  final VoidCallback? onOpenServices;
  final VoidCallback? onCancel;

  @override
  State<BookingDetailFinanceSection> createState() =>
      _BookingDetailFinanceSectionState();
}

class _BookingDetailFinanceSectionState
    extends State<BookingDetailFinanceSection> {
  late bool _detailsOpen = widget.showFeeDetailsInitially;
  bool _paymentsOpen = false;
  bool _extraOpen = false;
  bool _revisingProof = false;

  @override
  void didUpdateWidget(covariant BookingDetailFinanceSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view.raw['depositSubmittedAt'] !=
            widget.view.raw['depositSubmittedAt'] ||
        !widget.view.canRevisePaymentProof) {
      _revisingProof = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final BookingDetailViewData view = widget.view;
    final medication = SafeParse.parseMap(view.raw['medication']);
    final legacyRequest = SafeParse.parseMap(view.raw['medicationRequest']);
    final activeMedication = ![
      'declined',
      'cancelled',
    ].contains(medication['state']);
    final hasMedication = medication.isNotEmpty || legacyRequest.isNotEmpty;
    final payment = BookingDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const BookingDetailSectionTitle('費用與付款'),
          if (view.hasEarlyCheckout) ...[
            const SizedBox(height: 8),
            Text(
              view.earlyCheckoutLabel,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: BookingDetailUi.of(context).primary,
              ),
            ),
            const Text('原訂房費保留，減收與最終補款／退款以下方結算明細為準。'),
          ],
          if (!view.isDaycare)
            BookingChargeSummary(
              booking: view.raw,
              totalOverride: view.displayOrderTotal,
            )
          else ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: BookingDetailUi.of(context).iconSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    view.totalAmountLabel,
                    style: TextStyle(
                      fontSize: BookingDetailUi.captionSize,
                      color: BookingDetailUi.of(context).muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'NT\$ ${view.displayOrderTotal}',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: BookingDetailUi.of(context).text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _toggle(
              title: _detailsOpen ? '收起費用組成' : '查看費用組成與加購',
              open: _detailsOpen,
              onTap: () => setState(() => _detailsOpen = !_detailsOpen),
            ),
            if (_detailsOpen) ...[
              _feeDetails(view, includeTotal: false),
              if (hasMedication && medication['finalized'] != true)
                Text(_medicationFeeNote(medication, activeMedication)),
            ],
          ],
          if (view.daycareBillingRuleText.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              view.daycareBillingRuleText,
              style: TextStyle(
                fontSize: BookingDetailUi.captionSize,
                color: BookingDetailUi.of(context).muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (view.showDepositDue)
            _kv(
              '本次應付訂金',
              'NT\$ ${view.dueNowAmount}',
              valueColor: BookingDetailUi.of(context).primary,
            )
          else if (!BookingSettlementMath.isSettlementConfirmed(view.raw) &&
              view.payAmountType == 'full' &&
              !view.isPaidInFull &&
              view.dueNowAmount > 0)
            _kv(
              '本次應付全額',
              'NT\$ ${view.dueNowAmount}',
              valueColor: BookingDetailUi.of(context).primary,
            ),
          if (view.isDaycare)
            BookingMedicationChargeReconciliation(
              booking: view.raw,
              compact: true,
            ),
          if (widget.onOpenServices != null &&
              (hasMedication ||
                  SafeParse.parseMapList(view.raw['addons']).isNotEmpty))
            TextButton.icon(
              onPressed: widget.onOpenServices,
              icon: const Icon(Icons.event_note_outlined),
              label: const Text('查看服務與用藥紀錄'),
            ),
          const SizedBox(height: 8),
          Text(
            '付款進度',
            style: TextStyle(
              fontSize: BookingDetailUi.bodySize,
              fontWeight: FontWeight.w700,
              color: BookingDetailUi.of(context).text,
            ),
          ),
          const SizedBox(height: 8),
          if (!BookingSettlementMath.isSettlementConfirmed(view.raw)) ...[
            _kv('訂金', view.daycareDepositProgressLabel),
            _kv('結算尾款', view.daycareBalanceProgressLabel),
          ],
          _kv('已收款', 'NT\$ ${view.paidAmount}'),
          if (BookingSettlementMath.refundedAmount(view.raw) > 0) ...[
            _kv(
              '已完成退款',
              'NT\$ ${BookingSettlementMath.refundedAmount(view.raw)}',
            ),
            _kv('實收淨額', 'NT\$ ${BookingSettlementMath.netCollected(view.raw)}'),
          ],
          _kv(
            BookingSettlementMath.refundDue(data: view.raw) > 0
                ? '待退款'
                : view.dueNowAmount > 0
                ? '還需支付'
                : '款項已相符',
            'NT\$ ${BookingSettlementMath.refundDue(data: view.raw) > 0 ? BookingSettlementMath.refundDue(data: view.raw) : view.dueNowAmount}',
            valueColor: BookingDetailUi.of(context).primary,
          ),
          BookingPaymentDeadlineBanner(data: view.raw),
          _kv('付款方式', view.paymentMethodLabel),
          if (view.canChangePaymentChoice &&
              widget.onChangePayment != null) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: BookingDetailUi.of(context).text,
                  minimumSize: const Size(0, 48),
                  side: BorderSide(
                    color: BookingDetailUi.of(
                      context,
                    ).border.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: widget.loading ? null : widget.onChangePayment,
                icon: const Icon(Icons.swap_horiz),
                label: const Text('變更付款方式／付款金額'),
              ),
            ),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '付款狀態',
                  style: TextStyle(
                    fontSize: BookingDetailUi.bodySize,
                    color: BookingDetailUi.of(context).muted,
                  ),
                ),
              ),
              if (view.isPaidInFull)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ShopFrontendTheme.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '已付清',
                    style: TextStyle(
                      color: BookingDetailUi.of(context).success,
                      fontWeight: FontWeight.w700,
                      fontSize: BookingDetailUi.captionSize,
                    ),
                  ),
                )
              else
                Text(
                  view.paymentStatusLabel,
                  style: TextStyle(
                    fontSize: BookingDetailUi.bodySize,
                    color: view.remainingAmount > 0
                        ? BookingDetailUi.of(context).primary
                        : BookingDetailUi.of(context).text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (view.dueNowAmount > 0 &&
              widget.shopFlags.canCreateOnlinePayment) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: view.isBankTransfer ? null : widget.paymentActionKey,
                onPressed: widget.creatingPayment ? null : widget.onPayOnline,
                icon: widget.creatingPayment
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.payment),
                label: Text(
                  widget.creatingPayment
                      ? '正在建立付款...'
                      : view.paidAmount > 0
                      ? '支付剩餘金額 NT\$ ${view.dueNowAmount}'
                      : '立即付款 NT\$ ${view.dueNowAmount}',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BookingDetailUi.of(context).primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
          if (view.showBankTransferForm ||
              (_revisingProof && view.canRevisePaymentProof)) ...<Widget>[
            const SizedBox(height: 12),
            _bankForm(view),
          ] else if (view.isBankTransfer &&
              view.depositStatus == 'pending_review') ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ShopFrontendTheme.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '付款資料審核中',
                style: TextStyle(
                  color: BookingDetailUi.of(context).warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (view.canRevisePaymentProof && !_revisingProof) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('revise-payment-proof'),
              onPressed: widget.loading
                  ? null
                  : () => setState(() => _revisingProof = true),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('傳錯了？重新回傳'),
            ),
          ],
          if (view.isBankTransfer &&
              !view.showBankTransferForm &&
              !_revisingProof) ...<Widget>[
            if (BookingPaymentProof.shouldShow(view.raw)) ...<Widget>[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: BookingPaymentProofButton(data: view.raw),
              ),
            ],
          ],
          _toggle(
            title: '付款紀錄',
            open: _paymentsOpen,
            onTap: () {
              setState(() {
                _paymentsOpen = !_paymentsOpen;
              });
            },
          ),
          if (_paymentsOpen) _paymentHistory(view),
          if (view.showCancellationEntry && widget.onCancel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: widget.loading ? null : widget.onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
              child: const Text('取消訂單'),
            ),
          ],
          if (view.hasExtraCharges) ...<Widget>[
            _toggle(
              title: '費用附件與備註',
              open: _extraOpen,
              onTap: () {
                setState(() {
                  _extraOpen = !_extraOpen;
                });
              },
            ),
            if (_extraOpen) _extraCharges(view),
          ],
        ],
      ),
    );
    return payment;
  }

  Widget _kv(
    String label,
    String value, {
    bool emphasize = false,
    Color? valueColor,
  }) {
    final bool phone = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: phone
                    ? BookingDetailUi.captionSize
                    : BookingDetailUi.bodySize,
                color: BookingDetailUi.of(context).muted,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: emphasize
                    ? (phone ? 22 : BookingDetailUi.moneySize)
                    : BookingDetailUi.bodySize,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? BookingDetailUi.of(context).text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle({
    required String title,
    required bool open,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: BookingDetailUi.bodySize,
                  color: BookingDetailUi.of(context).primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              open ? Icons.expand_less : Icons.expand_more,
              color: BookingDetailUi.of(context).primary,
            ),
          ],
        ),
      ),
    );
  }

  String _medicationFeeNote(Map<String, dynamic> medication, bool active) {
    final advance = SafeParse.parseMoney(medication['advanceAmount']);
    final adjustment = advance > 0
        ? ' 原有 NT\$ $advance 列入預約應付，差額以整筆退房結算為準。'
        : '';
    if (!active) return '用藥協助未成立。$adjustment';
    if (medication['finalized'] == true && medication['finalAmount'] is num) {
      final amount = SafeParse.parseMoney(medication['finalAmount']);
      return '最終用藥費 NT\$ $amount 已取代原列用藥費，包含在訂單總額內，不是另外加收。$adjustment';
    }
    if (medication['agreedAmount'] is num) {
      final amount = SafeParse.parseMoney(medication['agreedAmount']);
      final agreed = medication['state'] == 'confirmed';
      return '${agreed ? '已同意的報價上限' : '店家提出的報價'} NT\$ $amount，最終費用待確認。$adjustment';
    }
    final estimate = SafeParse.parseMap(medication['estimate']);
    if (estimate['amount'] is num) {
      return '用藥預估 NT\$ ${SafeParse.parseMoney(estimate['amount'])}，依實際執行紀錄確認最終費用。$adjustment';
    }
    return '用藥費待店家確認。$adjustment';
  }

  Widget _feeDetails(BookingDetailViewData view, {bool includeTotal = true}) {
    final List<BookingDetailFeeLine> lines = view.feeLines
        .where((line) => includeTotal || !line.isTotal)
        .toList();
    return Column(
      children: <Widget>[
        for (int i = 0; i < lines.length; i++) ...<Widget>[
          if (i > 0) const Divider(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      lines[i].label,
                      style: TextStyle(
                        fontSize: BookingDetailUi.bodySize,
                        fontWeight: lines[i].isTotal
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: lines[i].isReference
                            ? BookingDetailUi.of(context).muted
                            : BookingDetailUi.of(context).text,
                      ),
                    ),
                    if (lines[i].subtitle.isNotEmpty)
                      Text(
                        lines[i].subtitle,
                        style: TextStyle(
                          fontSize: BookingDetailUi.captionSize,
                          color: BookingDetailUi.of(context).muted,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                lines[i].isReference && lines[i].amount == 0
                    ? ''
                    : '${lines[i].isDiscount ? '-' : ''}NT\$ ${lines[i].amount.abs()}',
                style: TextStyle(
                  fontSize: lines[i].isTotal ? 18 : BookingDetailUi.bodySize,
                  fontWeight: lines[i].isTotal
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: lines[i].isDiscount
                      ? BookingDetailUi.of(context).success
                      : BookingDetailUi.of(context).text,
                ),
              ),
            ],
          ),
        ],
        if (SafeParse.parseMapList(
          view.raw['specialDateSurchargeDetails'],
        ).isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          ...SafeParse.parseMapList(
            view.raw['specialDateSurchargeDetails'],
          ).map((Map<String, dynamic> item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${SafeParse.parseString(item['date'] ?? item['label'])}  NT\$ ${SafeParse.parseMoney(item['amount'])}',
                style: TextStyle(
                  fontSize: BookingDetailUi.captionSize,
                  color: BookingDetailUi.of(context).muted,
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _bankForm(BookingDetailViewData view) {
    final String bankName = SafeParse.parseString(view.raw['bankName']);
    final String accountName = SafeParse.parseString(view.raw['accountName']);
    final String accountNumber = SafeParse.parseString(
      view.raw['accountNumber'],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (view.depositStatus == 'needs_correction')
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ShopFrontendTheme.warningSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '店家請你重新回傳：${SafeParse.parseString(view.raw['paymentProofCorrectionReason'])}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        if (_revisingProof || view.depositStatus == 'needs_correction')
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              '請選擇正確照片再送出。新照片會交由店家重新核對，舊紀錄會保留。',
              style: TextStyle(fontSize: 12),
            ),
          ),
        Text(
          '銀行轉帳',
          key: widget.paymentActionKey,
          style: TextStyle(
            fontSize: BookingDetailUi.bodySize,
            fontWeight: FontWeight.w600,
            color: BookingDetailUi.of(context).text,
          ),
        ),
        const SizedBox(height: 8),
        _copyRow('銀行', bankName),
        _copyRow('戶名', accountName),
        if (accountName.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              '轉帳前請核對銀行畫面顯示的收款戶名。若戶名不同或有疑問，請先暫停轉帳，透過訂單聯絡店家。',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFFB42318),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        _copyRow('帳號', accountNumber),
        const SizedBox(height: 8),
        TextField(
          controller: widget.last5Controller,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: InputDecoration(
            labelText: '轉帳後五碼',
            helperText: '請輸入轉帳帳號後五碼',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 10),
        if (widget.hasPendingProof) const Text('照片已上傳。請按下方「送出付款資料」重試。'),
        if (widget.selectedProofBytes case final bytes?) ...[
          BankTransferProofPreview(bytes: bytes, accountName: accountName),
          const SizedBox(height: 8),
        ],
        if (BookingPaymentProof.records(view.raw).isEmpty)
          OutlinedButton.icon(
            onPressed: widget.loading ? null : widget.onUploadImage,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('上傳轉帳截圖（JPG／PNG，5MB 內）'),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              BookingPaymentProofButton(data: view.raw),
              OutlinedButton(
                onPressed: widget.loading ? null : widget.onUploadImage,
                child: Text(
                  _revisingProof || view.depositStatus == 'needs_correction'
                      ? '重新選擇付款照片'
                      : '新增付款回傳照片',
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: widget.loading ? null : widget.onSubmitDeposit,
            child: Text(widget.loading ? '送出中...' : '送出付款資料'),
          ),
        ),
      ],
    );
  }

  Widget _copyRow(String label, String value) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: TextStyle(
                fontSize: BookingDetailUi.captionSize,
                color: BookingDetailUi.of(context).muted,
              ),
            ),
          ),
          Expanded(child: Text(value)),
          IconButton(
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (!mounted) {
                return;
              }
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('已複製$label')));
            },
          ),
        ],
      ),
    );
  }

  Widget _paymentHistory(BookingDetailViewData view) {
    final String shopId = SafeParse.parseString(view.raw['shopId']);
    if (shopId.isEmpty) {
      return Text(
        '目前沒有可顯示的付款紀錄',
        style: TextStyle(
          fontSize: BookingDetailUi.captionSize,
          color: BookingDetailUi.of(context).muted,
        ),
      );
    }
    return StreamBuilder<List<PaymentModel>>(
      stream: PaymentService.instance.streamBookingPayments(
        shopId: shopId,
        bookingId: widget.bookingId,
      ),
      builder: (BuildContext context, AsyncSnapshot<List<PaymentModel>> snapshot) {
        if (snapshot.hasError) {
          if (kDebugMode) {
            debugPrint('[paymentHistory] ${snapshot.error}');
          }
          return Text(
            '付款紀錄暫時無法載入，請稍後重試',
            style: TextStyle(
              fontSize: BookingDetailUi.captionSize,
              color: BookingDetailUi.of(context).muted,
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          );
        }
        final List<PaymentModel> payments = snapshot.data!;
        if (payments.isEmpty) {
          return Text(
            '尚無付款紀錄',
            style: TextStyle(
              fontSize: BookingDetailUi.captionSize,
              color: BookingDetailUi.of(context).muted,
            ),
          );
        }
        return Column(
          children: payments.map((PaymentModel payment) {
            final String purpose = PaymentPurpose.displayLabel(
              payment.paymentPurpose,
              amountType: payment.amountType,
            );
            final DateTime at = payment.paidAt ?? payment.createdAt;
            final String when = _shortDate(at);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '$purpose｜${_method(payment.paymentMethod)}｜NT\$${payment.amount}｜${BookingDetailViewData.paymentRecordStatusLabel(payment.status)}',
                  ),
                  Text(
                    when,
                    style: TextStyle(
                      fontSize: BookingDetailUi.captionSize,
                      color: BookingDetailUi.of(context).muted,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  String _shortDate(DateTime value) {
    final DateTime local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }

  String _method(String method) {
    switch (method) {
      case PaymentMethodType.creditCard:
        return '信用卡';
      case PaymentMethodType.atm:
        return 'ATM';
      case PaymentMethodType.convenienceStoreCode:
        return '超商代碼';
      case PaymentMethodType.bankTransfer:
        return '銀行轉帳';
      case PaymentMethodType.cash:
        return '到店付款';
      default:
        return method;
    }
  }

  Widget _extraCharges(BookingDetailViewData view) {
    return Column(
      children: view.extraCharges.map((Map<String, dynamic> item) {
        final String title = SafeParse.parseString(
          item['title'],
          fallback: '額外費用',
        );
        final int amount = SafeParse.parseMoney(item['amount']);
        final String note = SafeParse.parseString(item['note']);
        final List<dynamic> images = SafeParse.parseList(item['imageUrls']);
        final String paidLabel;
        if (item.containsKey('paid') || item.containsKey('isPaid')) {
          paidLabel = SafeParse.parseBool(item['paid'] ?? item['isPaid'])
              ? '已付款'
              : '未付款';
        } else {
          paidLabel = '';
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(title)),
                  Text('NT\$ $amount'),
                ],
              ),
              if (note.isNotEmpty)
                Text(
                  note,
                  style: TextStyle(
                    fontSize: BookingDetailUi.captionSize,
                    color: BookingDetailUi.of(context).muted,
                  ),
                ),
              if (paidLabel.isNotEmpty)
                Text(
                  paidLabel,
                  style: TextStyle(
                    fontSize: BookingDetailUi.captionSize,
                    color: BookingDetailUi.of(context).muted,
                  ),
                ),
              if (images.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: images.map((dynamic url) {
                    final String src = url.toString();
                    return GestureDetector(
                      onTap: () {
                        showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            child: BookingDetailSoftNetworkImage(
                              url: src,
                              fit: BoxFit.contain,
                              fallbackIcon: Icons.broken_image_outlined,
                            ),
                          ),
                        );
                      },
                      child: BookingDetailSoftNetworkImage(
                        url: src,
                        width: 72,
                        height: 72,
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class BankTransferProofPreview extends StatelessWidget {
  const BankTransferProofPreview({
    super.key,
    required this.bytes,
    required this.accountName,
  });

  final Uint8List bytes;
  final String accountName;

  static Widget _image(Uint8List bytes) => Image.memory(
    bytes,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const Text('無法預覽這張照片'),
  );

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.image_search_outlined),
    label: const Text('查看這次回傳的截圖'),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('轉帳截圖'),
            if (accountName.isNotEmpty)
              Text(
                '收款戶名：$accountName',
                style: Theme.of(dialogContext).textTheme.bodyMedium,
              ),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: MediaQuery.sizeOf(dialogContext).height * .55,
          child: InteractiveViewer(
            maxScale: 5,
            child: Center(child: _image(bytes)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('返回核對'),
          ),
        ],
      ),
    ),
  );
}
