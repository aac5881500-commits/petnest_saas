part of 'shop_booking_page.dart';

extension _ShopBookingPageSummary on _ShopBookingPageState {
  Widget _buildBookingSummary(Map<String, dynamic> shop) {
    final Map<String, dynamic> discountInfo = _calculateMemberCouponInfo(shop);

    final int totalPrice = _payableTotal(shop);

    final MemberCouponModel? selectedCoupon = _selectedMemberCoupon;

    final String? couponUnavailableReason = selectedCoupon == null
        ? null
        : _memberCouponUnavailableReason(selectedCoupon);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingSummaryHelper.buildSummary(
          dailyCare: _dailyCareQuote(),
          theme: _suiteTheme(shop),
          couponSection:
              const [
                'editorial',
                'cream',
              ].contains(BookingPageAppearance.fromShop(shop).style)
              ? _buildMemberCouponSection()
              : null,
          startDateText: _formatDate(_startDate!),
          endDateText: _formatDate(_endDate!),
          nights: _nights,
          selectedPetIds: _selectedPetIds,
          pets: _pets,
          selectedRoomType: _selectedRoomType!,
          totalPrice: totalPrice,
          medicationEstimate: _medicationEstimate(shop),
          advanceMedication: _advanceMedicationAmount(shop) > 0,
          medicationNeedsQuote:
              _medicationRequest.isNotEmpty &&
              medMap(shop['medicationSetting'])['enabled'] == true &&
              _medicationEstimate(shop) == null,
          originalTotal: discountInfo['originalTotal'],
          discountAmount: discountInfo['discountAmount'] ?? 0,
          discountPercent: discountInfo['discountPercent'] ?? 0,
          discountMinNights: discountInfo['discountMinNights'] ?? 0,
          discountBase: (discountInfo['discountBase'] ?? '').toString(),

          discountCampaignName: (discountInfo['discountCampaignName'] ?? '')
              .toString(),

          discountValueType: (discountInfo['discountValueType'] ?? '')
              .toString(),

          discountValue: (discountInfo['discountValue'] ?? 0) as num,

          discountCampaignType: (discountInfo['discountCampaignType'] ?? '')
              .toString(),

          discountUsedNights: (discountInfo['discountUsedNights'] ?? 0).toInt(),

          remainingDiscountNights:
              (discountInfo['remainingDiscountNights'] ?? 0).toInt(),

          specialDateSurchargeAmount:
              (discountInfo['specialDateSurchargeAmount'] ?? 0).toInt(),

          specialDateSurchargeDetails: List<Map<String, dynamic>>.from(
            discountInfo['specialDateSurchargeDetails'] ?? const <dynamic>[],
          ),

          couponName: (discountInfo['couponName'] ?? '').toString(),
          couponDiscountAmount: (discountInfo['couponDiscountAmount'] ?? 0)
              .toInt(),
          pointAmount: _pointDiscountNtd,

          selectedTimeAddon: _selectedTimeAddon,
          selectedDepartureAddon: _selectedDepartureAddon,
          selectedValueServices: _selectedValueServices,
          selectedCustomServices: _selectedCustomServices,
          selectedDailyTimedServices: _selectedDailyTimedServices,
          addonData: _addonData,
        ),

        if (selectedCoupon != null && couponUnavailableReason != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ShopFrontendTheme.warningSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ShopFrontendTheme.warningColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: ShopFrontendTheme.warningColor,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '「${selectedCoupon.name}」目前未套用\n'
                    '$couponUnavailableReason',
                    style: TextStyle(
                      color: ShopFrontendTheme.warningColor,
                      fontSize: 13,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<Map<String, dynamic>> _buildAddonsData() {
    final List<Map<String, dynamic>> addons =
        BookingAddonsHelper.buildAddonsData(
          selectedTimeAddon: _selectedTimeAddon,
          selectedDepartureAddon: _selectedDepartureAddon,
          selectedValueServices: _selectedValueServices,
          selectedCustomServices: _selectedCustomServices,
          selectedDailyTimedServices: _selectedDailyTimedServices,
          addonData: _addonData,
          selectedPetIds: _selectedPetIds,
          pets: _pets,
        );
    final DailyCareEntitlement? care = _dailyCareQuote();
    final Map<String, dynamic>? line = care?.toAddonLine();
    if (line != null) {
      addons.add(line);
    }
    return addons;
  }
}
