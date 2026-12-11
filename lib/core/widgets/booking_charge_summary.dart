import '../models/medication_discount_notice.dart';
import 'package:flutter/material.dart';
import '../models/booking_charge_breakdown.dart';
import '../services/booking_settlement_math.dart';
import '../utils/safe_parse.dart';

class BookingChargeSummary extends StatelessWidget {
  const BookingChargeSummary({
    super.key,
    required this.booking,
    this.totalOverride,
    this.onViewMedication,
    this.preSettlement = false,
    this.medicationDetails,
  });
  final Map<String, dynamic> booking;
  final int? totalOverride;
  final VoidCallback? onViewMedication;
  final bool preSettlement;
  final Widget? medicationDetails;
  @override
  Widget build(BuildContext context) {
    final data = BookingChargeBreakdown(booking, totalOverride: totalOverride);
    final med = SafeParse.parseMap(booking['medication']);
    final pendingAtCheckout =
        preSettlement &&
        med.isNotEmpty &&
        med['finalized'] != true &&
        BookingSettlementMath.advanceMedicationAmount(booking) == 0 &&
        !['declined', 'cancelled'].contains(med['state']);
    final subtotal = data.subtotal - (pendingAtCheckout ? data.medication : 0);
    final difference = data.total - (subtotal + data.discount + data.manual);
    Widget row(String title, int amount, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontWeight: strong ? FontWeight.w800 : null),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${amount < 0 ? '−' : ''}NT\$ ${amount.abs()}',
            style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    Widget section(
      String id,
      String title,
      int amount,
      String caption,
      List<BookingChargeLine> lines, {
      String note = '',
      String? amountLabel,
    }) => Card.outlined(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        key: PageStorageKey((
          'charge-summary',
          booking['bookingCode'] ?? booking['bookingId'],
          id,
        )),
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amountLabel ?? 'NT\$ $amount',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        subtitle: Text(caption, style: const TextStyle(fontSize: 12)),
        children: [
          for (final line in lines)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: id == 'services'
                    ? const Color(0xFFFFF4E4)
                    : onViewMedication != null && id == 'medication'
                    ? const Color(0xFFF0EDFA)
                    : onViewMedication != null
                    ? const Color(0xFFF4F5F8)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: id == 'services'
                      ? const Color(0xFFFFD49B)
                      : onViewMedication != null && id == 'medication'
                      ? const Color(0xFFD9D1F0)
                      : onViewMedication != null
                      ? const Color(0xFFE3E5EB)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (line.amount != null)
                    row(line.label, line.amount!)
                  else
                    Text(
                      line.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  if (line.detail.isNotEmpty)
                    Text(
                      line.detail,
                      style: const TextStyle(fontSize: 12, height: 1.5),
                    ),
                ],
              ),
            ),
          if (lines.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('本訂單沒有此項明細'),
            ),
          if (id == 'medication' &&
              onViewMedication != null &&
              booking['medication'] is Map)
            OutlinedButton.icon(
              onPressed: onViewMedication,
              icon: const Icon(Icons.medication_outlined),
              label: const Text('查看用藥安排與紀錄'),
            ),
          if (note.isNotEmpty)
            Text(note, style: const TextStyle(fontSize: 12, height: 1.5)),
          if (id == 'medication' && medicationDetails != null) ...[
            const SizedBox(height: 12),
            medicationDetails!,
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(
          'lodging',
          '住宿費用',
          data.lodging,
          '${data.lodgingCaption}・點開看房費與多貓加價',
          data.lodgingKnown ? data.lodgingLines : const [],
          amountLabel: data.lodgingKnown ? null : '明細未保存',
        ),
        section(
          'services',
          '加值服務',
          data.services,
          '${data.serviceLines.length} 項・點開看各項金額',
          data.serviceLines,
        ),
        section(
          'medication',
          '用藥費用',
          data.medication,
          '${data.medicationCaption}・點開看清單與差額',
          data.medicationLines,
          note: pendingAtCheckout
              ? '預估用藥費尚未計入目前總額，退房依實際結果確認。'
              : data.medicationNote,
          amountLabel: pendingAtCheckout
              ? (data.medication > 0 ? '預估 NT\$ ${data.medication}' : '待確認')
              : null,
        ),
        const SizedBox(height: 4),
        const Text('總額與優惠', style: TextStyle(fontWeight: FontWeight.w800)),
        if (difference == 0) row('費用小計', subtotal),
        for (final line in data.discountLines) row(line.label, line.amount!),
        if (showMedicationDiscountNotice(booking))
          const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              medicationDiscountRule,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF94603C),
                height: 1.5,
              ),
            ),
          ),
        if (data.discountLines.isEmpty)
          const Text('本單未使用優惠折抵', style: TextStyle(fontSize: 12)),
        if (data.manual != 0)
          row(data.manual > 0 ? '店家加收' : '店家減收', data.manual),
        if (data.manual != 0 &&
            '${booking['manualAdjustReason'] ?? ''}'.trim().isNotEmpty)
          Text(
            '調整說明：${booking['manualAdjustReason']}',
            style: const TextStyle(fontSize: 12),
          ),
        if (difference != 0)
          Text(
            preSettlement
                ? '目前總額依訂單報價列示；部分費用明細未完整保存，請展開核對，退房時再確認實際費用。'
                : '此訂單部分原始費用明細未完整保存，請以已確認的最終應收為準。',
            style: TextStyle(fontSize: 12),
          ),
        const Divider(height: 20),
        row(preSettlement ? '目前訂單總額' : '最終應收', data.total, strong: true),
        if (preSettlement)
          const Text(
            '尚未退房結算；用藥與追加費用依實際結果核對。',
            style: TextStyle(fontSize: 12, height: 1.5),
          ),
      ],
    );
  }
}
