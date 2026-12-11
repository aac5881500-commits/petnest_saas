import 'package:flutter/material.dart';
import '../../../core/models/discount_campaign_model.dart';
import '../../../core/models/home_theme_model.dart';
import '../../../core/services/discount_campaign_customer_copy.dart';
import '../../shop/widgets/booking/booking_campaign_ui.dart';

class AdminManualCampaignList extends StatelessWidget {
  const AdminManualCampaignList({
    super.key,
    required this.campaigns,
    required this.theme,
    this.loading = false,
    this.failed = false,
    this.activeId = '',
    this.discountInfo,
    this.onRetry,
  });
  final List<DiscountCampaignModel> campaigns;
  final HomeThemeModel theme;
  final bool loading, failed;
  final String activeId;
  final Map<String, dynamic>? discountInfo;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final items = campaigns
        .where((item) => item.enabled && item.appliesToAccommodation)
        .toList();
    final amount = ((discountInfo?['discountAmount'] ?? 0) as num).toInt();
    final applied = amount > 0 && !loading && !failed;
    final name = (discountInfo?['discountCampaignName'] ?? '自動優惠').toString();
    final scope = switch (discountInfo?['discountBase']) {
      'total' => '包含加值服務；用藥費另計，不參與優惠。',
      'room_pet' => '適用住宿與寵物加價；加值服務、用藥費另計。',
      _ => '適用住宿費；寵物加價、加值服務及用藥費另計。',
    };
    return Card.outlined(
      color: applied
          ? Color.alphaBlend(
              theme.primaryColor.withValues(alpha: .06),
              theme.cardColor,
            )
          : theme.cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        key: const PageStorageKey('manual-stay-campaign-list'),
        leading: Icon(Icons.local_offer_outlined, color: theme.primaryColor),
        title: Text(
          '店家優惠活動（${items.length}）',
          style: TextStyle(
            color: theme.textColor,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: applied
            ? Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '已套用優惠 · $name',
                      style: TextStyle(
                        color: theme.textColor,
                        fontWeight: FontWeight.w700,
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
                      '$scope 點開可查看所有活動。',
                      style: const TextStyle(fontSize: 12, height: 1.5),
                    ),
                  ],
                ),
              )
            : Text(
                loading
                    ? '正在載入活動…'
                    : failed
                    ? '活動載入失敗，請展開重試'
                    : '查看已啟用活動與條件，避免漏看優惠',
                style: const TextStyle(fontSize: 12),
              ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          if (loading)
            const LinearProgressIndicator()
          else if (failed)
            TextButton(onPressed: onRetry, child: const Text('重新載入活動'))
          else ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '活動需符合日期、房型與會員等條件才會套用；開啟自動優惠後採最佳活動，不重複疊加。',
                style: TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('目前沒有已啟用的住宿優惠活動。'),
              ),
            for (final campaign in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  campaign.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    DiscountCampaignCustomerCopy.benefitLine(campaign),
                    DiscountCampaignCustomerCopy.restrictionChips(
                      campaign,
                    ).join('・'),
                  ].join('\n'),
                  style: const TextStyle(height: 1.6),
                ),
                isThreeLine: true,
                trailing: campaign.id == activeId
                    ? Icon(
                        Icons.check_circle,
                        color: theme.primaryColor,
                        semanticLabel: '本單已套用',
                      )
                    : const Icon(Icons.chevron_right),
                onTap: () => showBookingCampaignDetailSheet(
                  context: context,
                  campaign: campaign,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
