import '../models/discount_campaign_model.dart';
import '../models/member_coupon_model.dart';
import '../models/policy_applicable_service.dart';
import 'discount_campaign_customer_copy.dart';
import 'discount_promo_preview.dart';

class PromotionCopy {
  const PromotionCopy(this.name, this.description);
  static const empty = PromotionCopy('', '');
  final String name;
  final String description;
}

class PromotionCopySuggestions {
  PromotionCopySuggestions._();
  static String date(DateTime value) =>
      '${value.year}/${value.month}/${value.day}';
  static String period(DateTime start, DateTime end) =>
      '${date(start)}～${date(end)}';

  static PromotionCopy campaign(DiscountCampaignModel c) {
    if (!DiscountPromoPreview.campaignFormReady(c) ||
        (c.startAt != null &&
            c.endAt != null &&
            c.endAt!.isBefore(c.startAt!))) {
      return PromotionCopy.empty;
    }
    final String name = DiscountCampaignCustomerCopy.benefitLine(c);
    final List<String> lines = [
      '$name。',
      '適用服務：${PolicyApplicableService.displayLabel(c.applicableServices)}。',
      '${DiscountCampaignCustomerCopy.applyTargetLabel(c.applyTarget)}。',
    ];
    if (c.startAt != null && c.endAt != null) {
      final String label = switch (c.type) {
        DiscountCampaignType.limitedTime => '下單期間',
        DiscountCampaignType.stayDate => '服務日期',
        _ => '活動期間',
      };
      lines.add('$label：${period(c.startAt!, c.endAt!)}。');
    }
    if (c.type == DiscountCampaignType.stayDate) {
      lines.add(switch (c.dateMatchType) {
        DiscountDateMatchType.checkInDate => '入住／服務開始日須落在指定日期內。',
        DiscountDateMatchType.entireStay => '整段住宿／服務日期須落在指定日期內。',
        _ => '僅符合指定日期的服務費用享優惠。',
      });
    }
    if (c.type == DiscountCampaignType.newMember) {
      lines.add(
        c.newMemberEligibilityMode ==
                NewMemberEligibilityMode.createdAfterCampaign
            ? '限活動建立後加入本店的新會員。'
            : '限本店無過往有效訂單的會員。',
      );
      if (c.appliesToAccommodation) {
        lines.add('每位新會員共可享 ${c.newMemberDiscountNights} 晚優惠。');
      }
    }
    if (c.roomTypeIds.isNotEmpty) lines.add('限指定房型。');
    if (c.limitStayDate && c.stayStartAt != null && c.stayEndAt != null) {
      lines.add('住宿日期：${period(c.stayStartAt!, c.stayEndAt!)}。');
    }
    if (c.isPercent && c.maximumDiscountAmount > 0) {
      lines.add('最高折抵 ${DiscountPromoPreview.nt(c.maximumDiscountAmount)}。');
    }
    if (c.type != DiscountCampaignType.newMember && c.memberUsageLimit > 0) {
      lines.add('每位會員限用 ${c.memberUsageLimit} 次。');
    }
    if (c.totalUsageLimit > 0) lines.add('活動總限用 ${c.totalUsageLimit} 次。');
    lines.add(c.allowCouponTogether ? '可與符合條件的優惠券併用。' : '不可與優惠券併用。');
    return PromotionCopy(name, lines.join('\n'));
  }

  static PromotionCopy surcharge({
    required DateTime? start,
    required DateTime? end,
    required List<String> services,
    required int stayAmount,
    required int daycareAmount,
    required bool allRooms,
    required bool allowCampaign,
    required bool allowCoupon,
  }) {
    final bool stay = PolicyApplicableService.appliesTo(
      services,
      PolicyApplicableService.accommodation,
    );
    final bool daycare = PolicyApplicableService.appliesTo(
      services,
      PolicyApplicableService.daycare,
    );
    if (start == null ||
        end == null ||
        end.isBefore(start) ||
        (!stay && !daycare) ||
        (stay && stayAmount <= 0) ||
        (daycare && daycareAmount <= 0)) {
      return PromotionCopy.empty;
    }
    final String range = period(start, end);
    return PromotionCopy(
      '$range 特殊日期加價',
      [
        '服務日期於 $range 期間適用。',
        if (stay) '住宿每晚加價 ${DiscountPromoPreview.nt(stayAmount)}。',
        if (daycare) '安親每次加價 ${DiscountPromoPreview.nt(daycareAmount)}。',
        allRooms ? '適用全部房型。' : '限指定房型。',
        allowCampaign ? '可依條件套用自動優惠活動。' : '不套用自動優惠活動。',
        allowCoupon ? '可使用符合條件的優惠券。' : '不可使用優惠券。',
      ].join('\n'),
    );
  }

  static PromotionCopy coupon({
    required MemberCouponType type,
    required num value,
    required int minimum,
    required int maximum,
    required int nights,
    required String service,
    required int validDays,
    required int usageLimit,
    required MemberCouponApplyTarget target,
    required bool roomLimited,
  }) {
    final String name;
    switch (type) {
      case MemberCouponType.fixedAmount:
        if (value <= 0) return PromotionCopy.empty;
        name = '${DiscountPromoPreview.nt(value.round())} 折價券';
      case MemberCouponType.percent:
        if (value <= 0 || value > 100) return PromotionCopy.empty;
        name = value == 100
            ? '全額折抵券'
            : '${DiscountCampaignCustomerCopy.percentOffLabel(value)}優惠券';
      case MemberCouponType.freeStay:
        if (nights <= 0) return PromotionCopy.empty;
        name = '免費住宿 $nights 晚券';
      case MemberCouponType.freeService:
        if (service.trim().isEmpty) return PromotionCopy.empty;
        name = '$service免費服務券';
    }
    return PromotionCopy(
      name,
      [
        '使用本券可享$name。',
        if (type == MemberCouponType.fixedAmount ||
            type == MemberCouponType.percent) ...[
          if (minimum > 0) '消費滿 ${DiscountPromoPreview.nt(minimum)} 可使用。',
          switch (target) {
            MemberCouponApplyTarget.room => '僅折抵房價。',
            MemberCouponApplyTarget.roomAndPet => '僅折抵房價與寵物費。',
            MemberCouponApplyTarget.total => '折抵訂單總額。',
            MemberCouponApplyTarget.service => '限指定加購服務。',
          },
        ],
        if (type == MemberCouponType.percent && maximum > 0)
          '最高折抵 ${DiscountPromoPreview.nt(maximum)}。',
        if (type != MemberCouponType.freeService && roomLimited) '限指定房型。',
        validDays > 0 ? '發放後 $validDays 天內有效。' : '無有效期限。',
        usageLimit > 0 ? '本券可使用 $usageLimit 次。' : '本券不限使用次數。',
        '須先取得優惠券，並符合訂單使用條件。',
      ].join('\n'),
    );
  }

  static PromotionCopy reward({
    required String itemName,
    required int points,
    required bool coupon,
    required bool needsVerification,
    required int memberLimit,
  }) {
    if (itemName.trim().isEmpty || points <= 0) return PromotionCopy.empty;
    final String item = itemName.trim().replaceFirst(
      RegExp(r'^(?:\d+ 點兌換)+'),
      '',
    );
    if (item.isEmpty) return PromotionCopy.empty;
    final String name = '$points 點兌換$item';
    return PromotionCopy(
      String.fromCharCodes(name.runes.take(50)),
      [
        '使用 $points 點兌換$item。',
        coupon ? '兌換後取得優惠券，使用條件依優惠券設定。' : '兌換後請至店內領取，不提供宅配。',
        if (!coupon && needsVerification) '領取時須由店員核銷。',
        if (memberLimit > 0) '每位會員限兌換 $memberLimit 次。',
      ].join('\n'),
    );
  }
}
