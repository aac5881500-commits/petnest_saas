import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'booking_appearance_scope.dart';
import 'booking_editorial_design.dart';
// 檔案名稱：lib/features/shop/widgets/booking/booking_next_step_section.dart
// 功能說明：前台預約下一步按鈕：進入填寫資料頁

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/booking_fee_line_item.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/policy_applicable_service.dart';
import 'package:petnest_saas/features/booking/models/booking_form_submit_data.dart';
import 'package:petnest_saas/features/booking/pages/booking_form_page.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_step_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_submit_helper.dart';

class BookingNextStepSection extends StatelessWidget {
  const BookingNextStepSection({
    super.key,
    required this.canShow,
    required this.canSubmit,
    required this.isBlacklisted,
    required this.selectedRoomType,
    required this.nights,
    required this.totalPrice,
    this.advanceMedicationAmount = 0,
    required this.originalTotal,
    required this.discountAmount,
    required this.discountCampaignName,
    required this.specialDateSurchargeAmount,
    required this.selectedPetIds,
    required this.startDate,
    required this.endDate,
    required this.valueServices,
    required this.formKey,
    required this.shopId,
    required this.serviceTypes,
    required this.selectedServiceType,
    required this.customerNameController,
    required this.customerPhoneController,
    required this.noteController,
    required this.isSubmitting,
    required this.onServiceChanged,
    required this.onSubmitWithData,
    this.theme = HomeThemeModel.classicDefault,
    this.compact = false,
    this.shopName = '',
    this.selectedPets = const <Map<String, dynamic>>[],
  });

  final bool canShow;
  final bool canSubmit;
  final bool isBlacklisted;
  final Map<String, dynamic>? selectedRoomType;
  final int nights;
  final int totalPrice;
  final int advanceMedicationAmount;
  final int originalTotal;
  final int discountAmount;
  final String discountCampaignName;
  final int specialDateSurchargeAmount;
  final List<Map<String, dynamic>> valueServices;
  final List<String> selectedPetIds;
  final DateTime? startDate;
  final DateTime? endDate;
  final GlobalKey<FormState> formKey;
  final String shopId;
  final List<String> serviceTypes;
  final String? selectedServiceType;
  final TextEditingController customerNameController;
  final TextEditingController customerPhoneController;
  final TextEditingController noteController;
  final bool isSubmitting;

  final ValueChanged<String?> onServiceChanged;

  final Future<void> Function(BookingFormSubmitData data) onSubmitWithData;

  final HomeThemeModel theme;
  final bool compact;
  final String shopName;
  final List<Map<String, dynamic>> selectedPets;

  @override
  Widget build(BuildContext context) {
    if (!canShow) {
      return const SizedBox();
    }

    final appearance = BookingAppearanceScope.of(context);
    final frontendTheme = BookingAppearanceScope.frontendOf(context);
    final enabled = canSubmit && !isBlacklisted && selectedRoomType != null;

    return Column(
      children: [
        if (!compact) ...[const SizedBox(height: 8)],
        if (BookingAppearanceScope.of(context).style == 'cream')
          const BookingCreamProgress(step: 3),
        if (const [
          'editorial',
          'cream',
        ].contains(BookingAppearanceScope.of(context).style)) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('應付金額', style: BookingEditorial.title(16, context)),
              Flexible(
                child: Text(
                  'NT\$ $totalPrice',
                  style: BookingEditorial.title(27, context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('下一步將填寫聯絡與入住資料。', style: BookingEditorial.body(12, context)),
          const SizedBox(height: 10),
        ],
        BookingPrimaryButton(
          theme: theme,
          label: '下一步：填寫資料',
          onPressed: enabled
              ? () async {
                  if (startDate != null &&
                      endDate != null &&
                      selectedPetIds.isNotEmpty) {
                    try {
                      await BookingSubmitHelper.checkDuplicatePetBooking(
                        shopId: shopId,
                        selectedPetIds: selectedPetIds,
                        startDate: startDate!,
                        endDate: endDate!,
                      );
                    } catch (e) {
                      final message = e.toString().replaceFirst(
                        'Exception: ',
                        '',
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(message)));

                      return;
                    }
                  }

                  final basePrice = (selectedRoomType!['price'] ?? 0).toInt();

                  final int extraPrice =
                      ((selectedRoomType!['extraPrice'] ?? 0) is num
                      ? (selectedRoomType!['extraPrice'] as num).toInt()
                      : int.tryParse(
                              (selectedRoomType!['extraPrice'] ?? 0).toString(),
                            ) ??
                            0);

                  final petCount = (selectedRoomType!['selectedPetCount'] ?? 1)
                      .toInt();

                  final int extraPetCount = petCount > 1 ? petCount - 1 : 0;
                  final int extraPetTotal = extraPetCount * extraPrice * nights;
                  final String roomName = (selectedRoomType!['name'] ?? '住宿房型')
                      .toString();
                  final List<BookingFeeLineItem>
                  feeLines = <BookingFeeLineItem>[
                    BookingFeeLineItem(
                      label: '$roomName・固定日價',
                      amount: basePrice * nights,
                    ),
                    if (extraPetTotal > 0)
                      BookingFeeLineItem(
                        label: extraPetCount == 1
                            ? '第 2 隻寵物加收'
                            : '第 2～${extraPetCount + 1} 隻寵物加收',
                        amount: extraPetTotal,
                      ),
                    if (specialDateSurchargeAmount > 0)
                      BookingFeeLineItem(
                        label: '特殊日期加價',
                        amount: specialDateSurchargeAmount,
                      ),
                    ...valueServices.map(
                      (Map<String, dynamic> addon) => BookingFeeLineItem(
                        label: (addon['name'] ?? '加值服務').toString(),
                        amount: (addon['amount'] ?? addon['price'] ?? 0) is num
                            ? (addon['amount'] ?? addon['price'] as num).toInt()
                            : int.tryParse(
                                    (addon['amount'] ?? addon['price'] ?? 0)
                                        .toString(),
                                  ) ??
                                  0,
                      ),
                    ),
                    if (discountAmount > 0)
                      BookingFeeLineItem(
                        label: '優惠折抵',
                        amount: -discountAmount,
                        kind: BookingFeeLineKind.discount,
                      ),
                    if (advanceMedicationAmount > 0)
                      BookingFeeLineItem(
                        label: '用藥預估（隨預約收費）',
                        amount: advanceMedicationAmount,
                      ),
                    BookingFeeLineItem(
                      label: '預估總額',
                      amount: totalPrice,
                      kind: BookingFeeLineKind.total,
                    ),
                    BookingFeeLineItem(
                      label: '本次應付',
                      amount: totalPrice,
                      kind: BookingFeeLineKind.payable,
                    ),
                  ];

                  final int roomSubtotal =
                      (basePrice * nights) +
                      (extraPetCount * extraPrice * nights) +
                      specialDateSurchargeAmount;

                  if (!context.mounted) return;
                  Navigator.push(
                    context,
                    storefrontPageRoute(
                      context,
                      builder: (_) => BookingFormPage(
                        shopId: shopId,
                        appearance: appearance,
                        frontendTheme: frontendTheme,
                        shopName: shopName,
                        totalPrice: totalPrice,
                        advanceMedicationAmount: advanceMedicationAmount,
                        originalTotal: originalTotal,
                        discountAmount: discountAmount,
                        discountCampaignName: discountCampaignName,
                        roomPrice: roomSubtotal,
                        addons: valueServices,
                        formKey: formKey,
                        customerNameController: customerNameController,
                        customerPhoneController: customerPhoneController,
                        noteController: noteController,
                        serviceTypes: serviceTypes,
                        selectedServiceType: selectedServiceType,
                        onServiceChanged: onServiceChanged,
                        onSubmitWithData: onSubmitWithData,
                        onSubmit: () {},
                        isSubmitting: isSubmitting,
                        canSubmit: canSubmit,
                        isBlacklisted: isBlacklisted,
                        theme: theme,
                        termsServiceType: PolicyApplicableService.accommodation,
                        feeLineItems: feeLines,
                        showSubmitError: false,
                        selectedPets: selectedPets,
                      ),
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }
}
