import 'package:flutter/material.dart';
import '../../../core/services/booking_settlement_math.dart';
import '../../../core/services/daycare_payment_display.dart';
import '../../../core/widgets/booking_charge_summary.dart';
import 'admin_booking_detail_layout.dart';
import 'admin_booking_detail_payment_aside.dart';
import 'admin_booking_medication_fees.dart';
import 'admin_booking_extra_charge_section.dart';
import '../../../core/utils/safe_parse.dart';

/// Shared staff view for every accommodation order source before settlement.
class AdminBookingPreSettlementPanel extends StatelessWidget {
  const AdminBookingPreSettlementPanel({
    super.key,
    required this.shopId,
    required this.bookingId,
    required this.data,
    this.canEdit = false,
    this.onConfirmDeposit,
    this.onViewMedication,
  });
  final String shopId, bookingId;
  final Map<String, dynamic> data;
  final bool canEdit;
  final Future<void> Function()? onConfirmDeposit;
  final VoidCallback? onViewMedication;

  @override
  Widget build(BuildContext context) {
    if (BookingSettlementMath.isSettlementConfirmed(data)) {
      return const SizedBox.shrink();
    }
    return AdminBookingDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminBookingDetailPaymentAside(
            data: data,
            bookingId: bookingId,
            onConfirmDeposit: onConfirmDeposit,
            summaryOnly: true,
            embedded: true,
          ),
          const Divider(height: 28),
          const Text(
            '預約費用明細',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          BookingChargeSummary(
            booking: data,
            totalOverride: DaycarePaymentDisplay.resolveTotal(data),
            preSettlement: true,
            onViewMedication: onViewMedication,
            medicationDetails: AdminBookingMedicationFees.hasFeeData(data)
                ? AdminBookingMedicationFees(
                    booking: data,
                    inFinance: true,
                    canEdit: canEdit,
                    shopId: shopId,
                    bookingId: bookingId,
                  )
                : null,
          ),
          if (SafeParse.parseMapList(
            data['extraCharges'],
          ).any((item) => SafeParse.parseList(item['imageUrls']).isNotEmpty))
            ExpansionTile(
              title: const Text('費用憑證照片'),
              children: [
                AdminBookingExtraChargeSection(
                  data: data,
                  attachmentsOnly: true,
                ),
              ],
            ),
          const SizedBox(height: 12),
          ExpansionTile(
            key: PageStorageKey(('pre-settlement-evidence', bookingId)),
            tilePadding: EdgeInsets.zero,
            title: const Text('付款憑證與交易', style: TextStyle(fontSize: 14)),
            children: [
              AdminBookingDetailPaymentAside(
                data: data,
                bookingId: bookingId,
                onConfirmDeposit: onConfirmDeposit,
                evidenceOnly: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
