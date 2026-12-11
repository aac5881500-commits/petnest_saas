import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';

/// Manual booking preview of the campaign already included in the quote.
class AdminBookingCampaignNotice extends StatelessWidget {
  const AdminBookingCampaignNotice({
    super.key,
    required this.info,
    required this.theme,
  });
  final Map<String, dynamic>? info;
  final HomeThemeModel theme;

  @override
  Widget build(BuildContext context) {
    final amount = ((info?['discountAmount'] ?? 0) as num).toInt();
    if (amount <= 0) return const SizedBox.shrink();
    final name = (info?['discountCampaignName'] ?? '自動優惠').toString();
    final scope = switch (info?['discountBase']) {
      'total' => '包含加值服務；用藥費另計，不參與優惠。',
      'room_pet' => '優惠適用住宿與寵物加價；加值服務、用藥費另計。',
      _ => '優惠適用住宿費；寵物加價、加值服務及用藥費另計。',
    };
    return Container(
      key: const ValueKey('manual-booking-active-campaign'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.primaryColor.withValues(alpha: .3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_offer_outlined, color: theme.primaryColor, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '已套用優惠 · $name',
                  style: TextStyle(
                    color: theme.textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '目前已折 NT\$ $amount',
                  style: TextStyle(
                    color: theme.primaryColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  scope,
                  style: TextStyle(
                    color: theme.textColor.withValues(alpha: .7),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
