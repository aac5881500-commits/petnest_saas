import 'booking_stay_date_cards.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
// 檔案名稱：lib/features/admin/widgets/booking_order_card.dart
// 功能說明：後台訂單卡片（展開式升級版）
// 功能：
// - 預設顯示精簡訂單資訊
// - 點擊卡片展開顧客 / 寵物 / 付款 / 訂金資訊
// - 點擊「查看詳細」進入訂單詳細頁
// - 適合手機版後台快速掃描訂單

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/booking_kind.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/daycare_status_labels.dart';
import 'package:petnest_saas/core/services/daycare_time_helper.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';

class BookingOrderCard extends StatefulWidget {
  const BookingOrderCard({
    super.key,
    required this.bookingId,
    required this.data,
    required this.onTap,
    this.compact = false,
    this.selected = false,
  });

  final String bookingId;
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final bool compact, selected;

  @override
  State<BookingOrderCard> createState() => _BookingOrderCardState();
}

class _BookingOrderCardState extends State<BookingOrderCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    final DateTime? stayStart = DaycareStatusLabels.asDate(data['startDate']);
    final DateTime? stayEnd = DaycareStatusLabels.asDate(data['endDate']);
    final DateTime? serviceStart =
        DaycareStatusLabels.asDate(data['scheduledStartAt']) ?? stayStart;
    final DateTime? serviceEnd =
        DaycareStatusLabels.asDate(data['scheduledEndAt']) ?? stayEnd;

    final status = (data['status'] ?? 'pending').toString();
    final statusInfo = _statusInfo(status);

    final roomName = (data['roomName'] ?? '-').toString();

    final assignStatus = (data['assignStatus'] ?? 'assigned').toString();

    final isUnassigned = assignStatus == 'unassigned';

    final roomTypeName = (data['roomTypeName'] ?? '未設定房型').toString();

    final customerName = (data['customerName'] ?? '未填姓名').toString();
    final customerPhone = (data['customerPhone'] ?? '-').toString();

    final bool daycare = BookingKind.isDaycare(data);
    final int? nights = daycare
        ? null
        : (data['nights'] is num
              ? (data['nights'] as num).toInt()
              : (stayStart != null && stayEnd != null
                    ? _calcNights(stayStart, stayEnd)
                    : null));
    final String dateLine = daycare
        ? _daycareWhen(serviceStart, serviceEnd)
        : _stayWhen(stayStart, stayEnd);
    final Widget stayDateCards = BookingStayDateCards(
      compact: true,
      startLabel: stayStart == null ? '-' : _formatMd(stayStart),
      endLabel: stayEnd == null ? '-' : _formatMd(stayEnd),
      start: stayStart,
      end: stayEnd,
    );
    final int idCut = widget.bookingId.length < 8 ? widget.bookingId.length : 8;
    final String codeText =
        (data['bookingCode'] ?? '#${widget.bookingId.substring(0, idCut)}')
            .toString();

    final pets = (data['pets'] as List?) ?? [];
    final petNames = pets
        .map((e) {
          if (e is Map<String, dynamic>) {
            return (e['name'] ?? '').toString();
          }
          return '';
        })
        .where((name) => name.isNotEmpty)
        .join('、');

    if (widget.compact) {
      final colors = Theme.of(context).colorScheme;
      final pending = const {
        'pending',
        'pending_confirmation',
        'unpaid',
      }.contains(status);
      final review =
          data['depositStatus'] == 'pending_review' &&
          !const {
            'cancelled',
            'no_show',
            'completed',
            'checked_out',
          }.contains(status);
      final settlement =
          status == 'checked_out' ||
          BookingSettlementMath.isAwaitingClear(data);
      final room = isUnassigned
          ? (pending ? '確認後分房' : '待分房')
          : (roomName == '-' ? roomTypeName : roomName);
      final initial = BookingPaymentStatus.initialPaymentChoice(data);
      final refund = BookingSettlementMath.refundDue(data: data);
      final remaining = BookingSettlementMath.remainingDue(data: data);
      final String payment;
      if (settlement) {
        payment = refund > 0
            ? '待退款 NT\$ $refund'
            : remaining > 0
            ? '待收尾款 NT\$ $remaining'
            : '查看結算金額';
      } else if (review) {
        payment = '已回傳付款・待核對';
      } else if (const {'cancelled', 'no_show'}.contains(status)) {
        payment = '查看付款紀錄';
      } else if (BookingSettlementMath.isOrderComplete(data)) {
        payment = '已結清';
      } else if (!initial.settled && initial.amount > 0) {
        payment = '${initial.isFull ? '待收全額' : '待收訂金'} NT\$ ${initial.amount}';
      } else if (initial.settled) {
        payment = initial.isFull ? '已付全額' : '訂金已收';
      } else {
        payment = '無待收預約款';
      }
      final action = settlement
          ? '查看結算'
          : review
          ? '核對付款'
          : pending
          ? '查看並確認'
          : status == 'confirmed' && isUnassigned
          ? '安排房間'
          : '查看訂單';
      final now = DateTime.now().toUtc().add(const Duration(hours: 8));
      final date = serviceStart?.toUtc().add(const Duration(hours: 8));
      final today = date != null && DateUtils.isSameDay(date, now);
      final badge = today && pending
          ? _StatusInfo(
              '${daycare ? '今日安親' : '今日入住'}・${statusInfo.text}',
              statusInfo.color,
            )
          : statusInfo;
      final name = petNames.isEmpty ? customerName : petNames;
      final actionButton = FilledButton.tonal(
        onPressed: widget.onTap,
        child: Text(action),
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Material(
          color: widget.selected ? colors.primaryContainer : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: widget.selected ? colors.primary : colors.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, bounds) {
              if (bounds.maxWidth >= 700) {
                return InkWell(
                  onTap: widget.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '$customerName · $codeText',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 5,
                            children: [
                              if (daycare) Text(dateLine) else stayDateCards,
                              _statusChip(badge),
                            ],
                          ),
                        ),
                        Expanded(child: Text(room)),
                        Expanded(flex: 2, child: Text(payment)),
                        SizedBox(width: 126, child: actionButton),
                      ],
                    ),
                  ),
                );
              }
              return InkWell(
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 7,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '$customerName · $codeText',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (!daycare) stayDateCards,
                      if (daycare) Text(dateLine),
                      _statusChip(badge),
                      Text(room),
                      const Divider(height: 1),
                      Row(
                        spacing: 8,
                        children: [
                          const Icon(Icons.payments_outlined, size: 18),
                          Expanded(
                            child: Text(
                              payment,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          actionButton,
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    final totalPrice = data['totalPrice'] ?? 0;
    final depositAmount = data['depositAmount'] ?? 0;
    final InitialPaymentChoice initialChoice =
        BookingPaymentStatus.initialPaymentChoice(data);
    final String payAmountType = initialChoice.purpose;

    final String paymentTitle = initialChoice.typeLabel;

    final int paymentAmount = initialChoice.settled
        ? (initialChoice.isFull
              ? BookingPaymentStatus.resolveTotal(data)
              : BookingPaymentStatus.resolveDepositAmount(data))
        : initialChoice.amount;
    final bool depositPaid =
        data['depositPaid'] == true || data['depositStatus'] == 'confirmed';
    final bool paymentConfirmed = initialChoice.settled || depositPaid;

    final shopUnreadMessageCount = (data['shopUnreadMessageCount'] ?? 0) as int;

    final hasUnreadMessage = shopUnreadMessageCount > 0;

    final discountAmount = (data['discountAmount'] ?? 0) as num;
    final discountMinNights = (data['discountMinNights'] ?? 0) as num;
    final hasDiscount = discountAmount > 0;

    final isDepositReview = DaycareStatusLabels.isDepositReview(data);
    final bool isHistory = DaycareStatusLabels.isHistory(data);

    final paymentMethod = _paymentMethodText(data['paymentMethod']);
    final createdAtText = _formatDateTime(data['createdAt']);
    final depositExpireText = _formatDateTime(data['depositExpireAt']);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isHistory ? 0.03 : 0.055),
            blurRadius: isHistory ? 8 : 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          setState(() {
            _expanded = !_expanded;
          });
        },
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool wideCard = constraints.maxWidth >= 980;
            return Column(
              children: [
                if (bookingMedicationListSummary(data) case final summary?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        avatar: const Icon(Icons.medication_outlined, size: 18),
                        label: Text(summary),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
                  child: wideCard
                      ? _wideSummary(
                          roomLabel: isUnassigned ? '待分' : roomName,
                          roomTypeName: roomTypeName,
                          daycare: daycare,
                          dateLine: dateLine,
                          nights: nights,
                          codeText: codeText,
                          customerName: customerName,
                          customerPhone: customerPhone,
                          petNames: petNames,
                          statusInfo: statusInfo,
                          hasDiscount: hasDiscount,
                          discountAmount: discountAmount,
                          discountMinNights: discountMinNights,
                        )
                      : Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _roomBox(isUnassigned ? '待分' : roomName),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              roomTypeName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  (data['bookingKind'] ?? '') ==
                                                      'daycare'
                                                  ? Colors.orange.shade50
                                                  : Colors.blue.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              (data['bookingKind'] ?? '') ==
                                                      'daycare'
                                                  ? '安親'
                                                  : '住宿',
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          _statusChip(statusInfo),
                                        ],
                                      ),

                                      const SizedBox(height: 6),

                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              dateLine,
                                              style: TextStyle(
                                                color: Colors.grey.shade700,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (!daycare && nights != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '$nights 晚',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),

                                      const SizedBox(height: 5),

                                      Row(
                                        children: [
                                          Expanded(
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  codeText,
                                                  style: TextStyle(
                                                    color: Colors
                                                        .blueGrey
                                                        .shade700,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),

                                                if (data['source'] == 'admin')
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.blue.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '手動新增',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .blue
                                                            .shade800,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),

                                                if (isDepositReview)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.red.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '已回傳付款',
                                                      style: TextStyle(
                                                        color:
                                                            Colors.red.shade700,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),

                                                if (hasUnreadMessage)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.green.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '💬 新留言 $shopUnreadMessageCount',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .green
                                                            .shade800,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),

                                                if (isUnassigned)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.orange.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '待分房',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .orange
                                                            .shade800,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                if (hasDiscount)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.green.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '🏷 ${discountMinNights > 0 ? '滿${discountMinNights.toInt()}晚優惠' : '優惠'} -NT\$ ${discountAmount.toInt()}',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .green
                                                            .shade800,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),

                                          Icon(
                                            _expanded
                                                ? Icons.keyboard_arrow_up
                                                : Icons.keyboard_arrow_down,
                                            color: Colors.grey.shade700,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),
                            Divider(color: Colors.grey.shade200, height: 1),
                            const SizedBox(height: 10),

                            _compactInfoRow(
                              customerName: customerName,
                              customerPhone: customerPhone,
                              petNames: petNames,
                            ),
                          ],
                        ),
                ),

                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFFF0F1F5))),
                  ),
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        icon: Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          size: 18,
                        ),
                        label: Text(_expanded ? '收合摘要' : '付款與訂單摘要'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: widget.onTap,
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('開啟訂單'),
                      ),
                    ],
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 180),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      children: [
                        const SizedBox(height: 4),

                        _compactExpandBox(
                          customerName: customerName,
                          customerPhone: customerPhone,
                          petNames: petNames,
                          paymentMethod: paymentMethod,
                          depositExpireText: depositExpireText,
                          depositAmount: depositAmount,
                          paymentTitle: paymentTitle,
                          expireTitle: payAmountType == 'full'
                              ? '付款期限'
                              : '訂金期限',
                          depositText:
                              !initialChoice.isFull && depositAmount <= 0
                              ? '無需訂金'
                              : paymentConfirmed
                              ? '已確認'
                              : '尚未確認',
                          depositColor:
                              !initialChoice.isFull && depositAmount <= 0
                              ? Colors.grey
                              : paymentConfirmed
                              ? Colors.green
                              : Colors.orange,
                        ),

                        Row(
                          children: [
                            Expanded(
                              child: _amountBox(
                                title: '總金額',
                                value: 'NT\$ $totalPrice',
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _amountBox(
                                title: paymentTitle,
                                value: paymentAmount > 0
                                    ? 'NT\$ $paymentAmount'
                                    : (initialChoice.isFull
                                          ? 'NT\$ 0'
                                          : '無需訂金'),
                                color: paymentAmount > 0
                                    ? paymentConfirmed
                                          ? Colors.green
                                          : Colors.orange
                                    : Colors.grey,
                                subText: paymentAmount > 0
                                    ? paymentConfirmed
                                          ? '已確認'
                                          : '尚未確認'
                                    : null,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        if (!isHistory && BookingPaymentProof.shouldShow(data))
                          Align(
                            alignment: Alignment.centerLeft,
                            child: BookingPaymentProofButton(data: data),
                          ),

                        if (!isHistory && BookingPaymentProof.shouldShow(data))
                          const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '下訂時間：$createdAtText',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: widget.onTap,
                              icon: const Icon(Icons.open_in_new, size: 16),
                              label: const Text('查看詳細'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _wideSummary({
    required String roomLabel,
    required String roomTypeName,
    required bool daycare,
    required String dateLine,
    required int? nights,
    required String codeText,
    required String customerName,
    required String customerPhone,
    required String petNames,
    required _StatusInfo statusInfo,
    required bool hasDiscount,
    required num discountAmount,
    required num discountMinNights,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _roomBox(roomLabel),
        const SizedBox(width: 14),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                roomTypeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                codeText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.blueGrey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                customerPhone,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                petNames.isEmpty ? '無寵物資料' : '🐾 $petNames',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            _statusChip(statusInfo),
            if (!daycare && nights != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '$nights 晚',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
            if (hasDiscount) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                daycare
                    ? '優惠 -NT\$ ${discountAmount.toInt()}'
                    : '${discountMinNights > 0 ? '滿${discountMinNights.toInt()}晚' : '優惠'} -NT\$ ${discountAmount.toInt()}',
                style: TextStyle(
                  color: Colors.green.shade800,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _roomBox(String roomName) {
    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E6F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.meeting_room_outlined,
            size: 20,
            color: Color(0xFF526197),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                roomName,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF39465B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _compactInfoRow({
    required String customerName,
    required String customerPhone,
    required String petNames,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Icon(Icons.person, size: 17, color: Colors.grey.shade600),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Icon(Icons.phone, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 4),
            Text(
              customerPhone,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Icon(Icons.pets, size: 17, color: Colors.grey.shade600),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                petNames.isEmpty ? '無寵物資料' : petNames,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _compactExpandBox({
    required String customerName,
    required String customerPhone,
    required String petNames,
    required String paymentMethod,
    required String depositText,
    required String depositExpireText,
    required num depositAmount,
    required Color depositColor,
    required String paymentTitle,
    required String expireTitle,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          /// 第一排
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _miniInfo(
                  icon: Icons.person,
                  label: '姓名',
                  value: customerName,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: _miniInfo(
                  icon: Icons.phone,
                  label: '電話',
                  value: customerPhone,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          /// 第二排
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _miniInfo(
                  icon: Icons.pets,
                  label: '寵物',
                  value: petNames.isEmpty ? '無寵物資料' : petNames,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: _miniInfo(
                  icon: Icons.credit_card,
                  label: '付款',
                  value: paymentMethod,
                ),
              ),
            ],
          ),

          /// 第三排
          if (BookingPaymentStatus.showPaymentDeadline(widget.data) &&
              depositExpireText != '-') ...[
            const SizedBox(height: 14),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _miniInfo(
                    icon: Icons.verified,
                    label: paymentTitle,
                    value: depositText,
                    valueColor: depositColor,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: _miniInfo(
                    icon: Icons.schedule,
                    label: expireTitle,
                    value: depositExpireText,
                    valueColor: Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _miniInfo(
                    icon: Icons.verified,
                    label: paymentTitle,
                    value: depositText,
                    valueColor: depositColor,
                  ),
                ),

                const SizedBox(width: 16),

                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _amountBox({
    required String title,
    required String value,
    required Color color,
    String? subText,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          if (subText != null)
            Text(
              subText,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusChip(_StatusInfo info) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        info.text,
        style: TextStyle(
          color: info.color,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  int _calcNights(DateTime start, DateTime end) {
    final diff = end.difference(start).inDays;
    return diff <= 0 ? 1 : diff;
  }

  String _formatMd(DateTime date) {
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$m/$d';
  }

  String _stayWhen(DateTime? start, DateTime? end) {
    if (start == null && end == null) {
      return '日期未填';
    }
    if (start == null) {
      return '→ ${_formatMd(end!)}';
    }
    if (end == null) {
      return _formatMd(start);
    }
    return '${_formatMd(start)} → ${_formatMd(end)}';
  }

  String _daycareWhen(DateTime? start, DateTime? end) {
    if (start == null) {
      return '日期未填';
    }
    final String day = _formatMd(start);
    final String begin = DaycareTimeHelper.formatHm(start);
    if (end == null) {
      return '$day $begin';
    }
    return '$day $begin–${DaycareTimeHelper.formatHm(end)}';
  }

  String _formatDateTime(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      final y = date.year.toString().padLeft(4, '0');
      final m = date.month.toString().padLeft(2, '0');
      final d = date.day.toString().padLeft(2, '0');
      final h = date.hour.toString().padLeft(2, '0');
      final min = date.minute.toString().padLeft(2, '0');
      return '$y-$m-$d $h:$min';
    }

    return '-';
  }

  String _paymentMethodText(dynamic value) {
    switch (value) {
      case 'cash':
        return '到店付款';
      case 'transfer':
        return '銀行轉帳';
      default:
        return '未設定';
    }
  }

  _StatusInfo _statusInfo(String status) {
    final bool daycare = BookingKind.isDaycare(widget.data);
    if (daycare) {
      final String text = DaycareStatusLabels.primary(widget.data);
      switch (text) {
        case '已確認':
        case '已分房':
          return _StatusInfo(text, Colors.blue);
        case '安親中':
          return _StatusInfo(text, Colors.green);
        case '已完成':
          return _StatusInfo(text, const Color(0xFF00695C));
        case '已取消':
          return _StatusInfo(text, const Color(0xFFE57373));
        default:
          return _StatusInfo(text, Colors.orange);
      }
    }
    switch (status) {
      case 'confirmed':
        return _StatusInfo('已確認', Colors.blue);
      case 'checked_in':
        return _StatusInfo('入住中', Colors.green);
      case 'checked_out':
        return _StatusInfo('已退房／待結清', Colors.orange);
      case 'completed':
        return _StatusInfo('已完成', const Color(0xFF00695C));
      case 'cancelled':
      case 'no_show':
        return _StatusInfo('已取消', const Color(0xFFE57373));
      case 'unpaid':
        return _StatusInfo('尚未付款', Colors.red);
      default:
        return _StatusInfo('待確認', Colors.orange);
    }
  }
}

Widget _miniInfo({
  required IconData icon,
  required String label,
  required String value,
  Color? valueColor,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: Colors.blue.shade600),
      const SizedBox(width: 5),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: valueColor ?? Colors.black87,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _StatusInfo {
  const _StatusInfo(this.text, this.color);

  final String text;
  final Color color;
}
