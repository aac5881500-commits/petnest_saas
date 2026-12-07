import 'package:flutter/material.dart';
import '../../../../core/services/booking_settlement_math.dart';
import '../../../../core/utils/safe_parse.dart';

/// Replaces the amount already included in the order; never a second charge.
class BookingMedicationChargeReconciliation extends StatelessWidget {
  const BookingMedicationChargeReconciliation({
    super.key,
    required this.booking,
    this.compact = false,
  });
  final Map<String, dynamic> booking;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final medication = SafeParse.parseMap(booking['medication']);
    final advance = SafeParse.parseMoney(medication['advanceAmount']);
    if (advance <= 0 || medication['finalized'] != true) {
      return const SizedBox.shrink();
    }
    final actual = SafeParse.parseMoney(medication['finalAmount']);
    final difference = actual - advance;
    final manual = SafeParse.parseMoney(booking['manualAdjust']);
    final total = BookingSettlementMath.expectedTotal(data: booking);
    final net = BookingSettlementMath.netCollected(booking);
    final due = BookingSettlementMath.remainingDue(data: booking);
    final refund = BookingSettlementMath.refundDue(data: booking);
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          '用藥對帳：原列 NT\$ $advance → 最終 NT\$ $actual，${difference < 0
              ? '已扣回應收'
              : difference > 0
              ? '增加應收'
              : '差額'} NT\$ ${difference.abs()}。最終費已含訂單總額，不會重複收取；退款是否完成請見收退款紀錄。',
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '用藥費對帳・不會重複收費',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          row('原列用藥費（已含原訂單）', 'NT\$ $advance'),
          row('最終用藥費（取代原列）', 'NT\$ $actual'),
          row(
            difference < 0
                ? '已扣回訂單應收'
                : difference > 0
                ? '用藥增加應收'
                : '用藥費無差額',
            'NT\$ ${difference.abs()}',
          ),
          const Text(
            '最終用藥費已包含在訂單總額，不會再收一次。差額先調整整筆應收，不代表已完成退款。',
            style: TextStyle(fontSize: 12),
          ),
          if (manual != 0)
            row(
              manual > 0 ? '另有店家加收（已計入總額）' : '另有店家減收（已計入總額）',
              'NT\$ ${manual.abs()}',
            ),
          const Divider(height: 20),
          row('調整後整筆應收', 'NT\$ $total'),
          row('整筆實收淨額', 'NT\$ $net'),
          row(
            refund > 0
                ? '整筆待退款'
                : due > 0
                ? '整筆還需補款'
                : '款項已相符',
            'NT\$ ${refund > 0 ? refund : due}',
          ),
        ],
      ),
    );
  }
}
