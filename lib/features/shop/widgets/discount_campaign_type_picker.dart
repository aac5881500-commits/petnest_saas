// 檔案名稱：lib/features/shop/widgets/discount_campaign_type_picker.dart
// 功能說明：建立優惠活動時以卡片網格選擇類型，不使用清單式 bottom sheet。

import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_editor_layout.dart';
import 'package:petnest_saas/core/models/discount_campaign_model.dart';
import 'package:petnest_saas/core/services/daycare_settings_service.dart';
import 'package:petnest_saas/core/services/shop_service.dart';

class DiscountCampaignTypeMeta {
  const DiscountCampaignTypeMeta({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.tint,
    required this.accent,
    required this.serviceSummary,
    this.footnote = '',
    this.allowsDaycare = true,
  });

  final DiscountCampaignType type;
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color tint;
  final Color accent;
  final String serviceSummary;
  final String footnote;
  final bool allowsDaycare;

  static const List<DiscountCampaignTypeMeta> selectable =
      <DiscountCampaignTypeMeta>[
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.newMember,
          title: '新會員優惠',
          subtitle: '提供新加入會員的首筆優惠',
          badge: '住宿、安親可用',
          icon: Icons.person_add_alt_1_outlined,
          tint: Color(0xFFE3F2FD),
          accent: Color(0xFF1565C0),
          serviceSummary: '住宿與安親皆可設定',
        ),
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.longStay,
          title: '長住優惠',
          subtitle: '入住達指定晚數後自動折抵',
          badge: '僅住宿',
          icon: Icons.hotel_outlined,
          tint: Color(0xFFE8EAF6),
          accent: Color(0xFF3949AB),
          serviceSummary: '僅住宿，安親不適用',
          footnote: '安親不適用',
          allowsDaycare: false,
        ),
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.stayDate,
          title: '指定服務日期優惠',
          subtitle: '指定住宿或安親服務日期享優惠',
          badge: '住宿、安親可用',
          icon: Icons.calendar_month_outlined,
          tint: Color(0xFFFFF3E0),
          accent: Color(0xFFEF6C00),
          serviceSummary: '住宿與安親皆可設定',
        ),
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.roomType,
          title: '指定房型／安親方案優惠',
          subtitle: '指定住宿房型或安親方案才可套用',
          badge: '依服務選擇',
          icon: Icons.meeting_room_outlined,
          tint: Color(0xFFF3E5F5),
          accent: Color(0xFF7B1FA2),
          serviceSummary: '依服務選擇住宿房型或安親方案',
        ),
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.minimumAmount,
          title: '滿額優惠',
          subtitle: '訂單達指定金額後自動折抵',
          badge: '住宿、安親可用',
          icon: Icons.account_balance_wallet_outlined,
          tint: Color(0xFFE8F5E9),
          accent: Color(0xFF2E7D32),
          serviceSummary: '住宿與安親皆可設定',
        ),
        DiscountCampaignTypeMeta(
          type: DiscountCampaignType.limitedTime,
          title: '限時下單優惠',
          subtitle: '在指定下單期間建立訂單即可使用',
          badge: '住宿、安親可用',
          icon: Icons.schedule_outlined,
          tint: Color(0xFFFFF8E1),
          accent: Color(0xFFF9A825),
          serviceSummary: '住宿與安親皆可設定',
        ),
      ];

  DiscountCampaignTypeMeta presented({required bool daycareOn}) {
    if (daycareOn) {
      return this;
    }
    final String nextTitle = type == DiscountCampaignType.roomType
        ? '指定房型優惠'
        : title;
    final String nextSubtitle = switch (type) {
      DiscountCampaignType.stayDate => '指定住宿日期享優惠',
      DiscountCampaignType.roomType => '指定住宿房型才可套用',
      _ => subtitle,
    };
    return DiscountCampaignTypeMeta(
      type: type,
      title: nextTitle,
      subtitle: nextSubtitle,
      badge: allowsDaycare ? '住宿可用' : badge,
      icon: icon,
      tint: tint,
      accent: accent,
      serviceSummary: allowsDaycare ? '僅住宿可設定' : '僅住宿',
      footnote: '',
      allowsDaycare: allowsDaycare,
    );
  }

  static DiscountCampaignTypeMeta of(DiscountCampaignType type) {
    for (final DiscountCampaignTypeMeta item in selectable) {
      if (item.type == type) {
        return item;
      }
    }
    return DiscountCampaignTypeMeta(
      type: type,
      title: 'Google 評論優惠',
      subtitle: '完成評論驗證後可套用',
      badge: '既有活動',
      icon: Icons.reviews_outlined,
      tint: Color(0xFFF5F5F5),
      accent: Color(0xFF616161),
      serviceSummary: '依原活動設定',
    );
  }
}

class DiscountCampaignTypePickerPage extends StatelessWidget {
  const DiscountCampaignTypePickerPage({
    super.key,
    this.shopId = '',
    this.onPicked,
    this.onDismiss,
  });

  final String shopId;
  final ValueChanged<DiscountCampaignType>? onPicked;
  final VoidCallback? onDismiss;

  void _pick(BuildContext context, DiscountCampaignType type) {
    if (onPicked != null) {
      onPicked!(type);
      return;
    }
    Navigator.pop(context, type);
  }

  void _close(BuildContext context) {
    if (onDismiss != null) {
      onDismiss!();
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: promotionCanvas,
      appBar: AppBar(
        title: const Text(
          '建立優惠活動',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: '關閉',
          onPressed: () => _close(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final bool narrow = constraints.maxWidth < 340;
          final double scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final int columns = narrow ? 1 : (desktop ? 3 : 2);
          final double cardHeight =
              (desktop ? 174 : 174) + (scale > 1 ? (scale - 1) * 90 : 0);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(desktop ? 28 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const PromotionSectionHeading(
                      number: '01',
                      title: '選擇優惠類型',
                      subtitle: '依活動目的選擇，接著設定條件與優惠內容。',
                    ),
                    const SizedBox(height: 24),
                    _TypeGrid(
                      shopId: shopId,
                      columns: columns,
                      cardHeight: cardHeight,
                      onSelect: (DiscountCampaignType type) =>
                          _pick(context, type),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE3E6EF)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: promotionAccent,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '設定好條件後，會提供建議名稱與說明。你可以自由選用，或寫下自己的活動文案。',
                              style: TextStyle(
                                color: Color(0xFF596579),
                                fontSize: 13,
                                height: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TypeGrid extends StatelessWidget {
  const _TypeGrid({
    required this.shopId,
    required this.columns,
    required this.cardHeight,
    required this.onSelect,
  });

  final String shopId;
  final int columns;
  final double cardHeight;
  final ValueChanged<DiscountCampaignType> onSelect;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: shopId.trim().isEmpty
          ? const Stream<Map<String, dynamic>?>.empty()
          : ShopService.instance.streamShop(shopId),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<Map<String, dynamic>?> shopSnap,
          ) {
            final bool daycareOn = shopId.trim().isEmpty
                ? true
                : DaycareSettingsService.instance.isEnabledForShop(
                    shop: shopSnap.data,
                  );
            final List<DiscountCampaignTypeMeta> items =
                DiscountCampaignTypeMeta.selectable
                    .map(
                      (DiscountCampaignTypeMeta item) =>
                          item.presented(daycareOn: daycareOn),
                    )
                    .toList();
            return _grid(items);
          },
    );
  }

  Widget _grid(List<DiscountCampaignTypeMeta> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: cardHeight,
      ),
      itemBuilder: (BuildContext context, int index) {
        return _TypeCard(meta: items[index], onSelect: onSelect);
      },
    );
  }
}

class _TypeCard extends StatefulWidget {
  const _TypeCard({required this.meta, required this.onSelect});

  final DiscountCampaignTypeMeta meta;
  final ValueChanged<DiscountCampaignType> onSelect;

  @override
  State<_TypeCard> createState() => _TypeCardState();
}

class _TypeCardState extends State<_TypeCard> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final DiscountCampaignTypeMeta meta = widget.meta;
    final bool active = _hover || _pressed;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: active ? meta.tint : Colors.white,
        elevation: _hover ? 1 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onHighlightChanged: (bool value) => setState(() => _pressed = value),
          onTap: () => widget.onSelect(meta.type),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? meta.accent : const Color(0xFFE0E0E0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: meta.tint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(meta.icon, color: meta.accent, size: 21),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: active ? meta.accent : const Color(0xFFA6ADBC),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  meta.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: promotionInk,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    color: Colors.grey.shade700,
                  ),
                ),
                const Spacer(),
                Row(
                  children: <Widget>[
                    Flexible(child: _badge(meta.badge, meta.accent, meta.tint)),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Colors.grey.shade500,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color accent, Color tint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: accent,
        ),
      ),
    );
  }
}
