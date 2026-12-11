import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/discount_campaign_model.dart';
import 'package:petnest_saas/core/models/member_coupon_model.dart';
import 'package:petnest_saas/core/models/policy_applicable_service.dart';
import 'package:petnest_saas/core/services/promotion_copy_suggestions.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_copy_suggestion.dart';

void main() {
  test('long stay uses actual conditions and percentage means amount off', () {
    final copy = PromotionCopySuggestions.campaign(
      DiscountCampaignModel(
        id: 'test',
        shopId: 'shop',
        name: 'custom',
        type: DiscountCampaignType.longStay,
        valueType: DiscountValueType.percent,
        applyTarget: DiscountApplyTarget.room,
        discountValue: 15,
        enabled: true,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        minimumNights: 5,
        maximumDiscountAmount: 500,
        memberUsageLimit: 2,
        allowCouponTogether: false,
      ),
    );
    expect(copy.name, '入住滿 5 晚享 8.5 折');
    expect(copy.description, contains('最高折抵 NT\$500'));
    expect(copy.description, contains('每位會員限用 2 次'));
    expect(copy.description, contains('不可與優惠券併用'));
  });

  PromotionCopy coupon(
    MemberCouponType type, {
    num value = 15,
    String service = '',
  }) => PromotionCopySuggestions.coupon(
    type: type,
    value: value,
    minimum: 1000,
    maximum: 300,
    nights: 2,
    service: service,
    validDays: 30,
    usageLimit: 1,
    target: MemberCouponApplyTarget.room,
    roomLimited: true,
  );

  test('coupon copy respects percentage, expiry and room restrictions', () {
    final copy = coupon(MemberCouponType.percent);
    expect(copy.name, '8.5 折優惠券');
    expect(copy.description, contains('消費滿 NT\$1,000'));
    expect(copy.description, contains('僅折抵房價'));
    expect(copy.description, contains('發放後 30 天'));
    expect(copy.description, contains('限指定房型'));
    expect(coupon(MemberCouponType.percent, value: 100).name, '全額折抵券');
    expect(coupon(MemberCouponType.percent, value: 101).name, isEmpty);
  });

  test('free service and stay coupons ignore irrelevant amount fields', () {
    expect(coupon(MemberCouponType.freeService).name, isEmpty);
    final service = coupon(MemberCouponType.freeService, service: '洗澡');
    expect(service.name, '洗澡免費服務券');
    expect(service.description, isNot(contains('消費滿')));
    expect(service.description, isNot(contains('房型')));
    expect(coupon(MemberCouponType.freeStay).name, '免費住宿 2 晚券');
  });

  test('surcharge copy distinguishes services and blocked discounts', () {
    final copy = PromotionCopySuggestions.surcharge(
      start: DateTime(2026, 12, 20),
      end: DateTime(2026, 12, 25),
      services: [
        PolicyApplicableService.accommodation,
        PolicyApplicableService.daycare,
      ],
      stayAmount: 300,
      daycareAmount: 100,
      allRooms: false,
      allowCampaign: false,
      allowCoupon: false,
    );
    expect(copy.name, contains('2026/12/20～2026/12/25'));
    expect(copy.description, contains('住宿每晚加價 NT\$300'));
    expect(copy.description, contains('安親每次加價 NT\$100'));
    expect(copy.description, contains('不可使用優惠券'));
  });

  test('reward copy remains stable after reapplying and changing points', () {
    final copy = PromotionCopySuggestions.reward(
      itemName: '100 點兌換貓零食',
      points: 200,
      coupon: false,
      needsVerification: true,
      memberLimit: 3,
    );
    expect(copy.name, '200 點兌換貓零食');
    expect(copy.description, contains('每位會員限兌換 3 次'));
    expect(copy.description, contains('店員核銷'));
    expect(copy.description, contains('不提供宅配'));
  });

  testWidgets('suggestions are optional and require approval to replace text', (
    tester,
  ) async {
    final name = TextEditingController(text: '店主自訂');
    final description = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PromotionCopySuggestion(
            name: '建議名稱',
            description: '建議說明',
            nameController: name,
            descriptionController: description,
          ),
        ),
      ),
    );
    expect(name.text, '店主自訂');
    expect(description.text, isEmpty);
    await tester.tap(find.text('套用說明'));
    await tester.pumpAndSettle();
    expect(description.text, '建議說明');
    expect(name.text, '店主自訂');
    await tester.tap(find.text('套用名稱'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保留原文'));
    await tester.pumpAndSettle();
    expect(name.text, '店主自訂');
    await tester.tap(find.text('套用名稱'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('替換'));
    await tester.pumpAndSettle();
    expect(name.text, '建議名稱');
    name.text = '店主再修改';
    await tester.pumpAndSettle();
    expect(name.text, '店主再修改');
    await tester.pumpWidget(const SizedBox());
    name.dispose();
    description.dispose();
  });
}
