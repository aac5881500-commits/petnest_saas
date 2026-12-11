part of 'shop_booking_page.dart';

extension _ShopBookingPageDiscounts on _ShopBookingPageState {
  bool get _campaignSelectionComplete {
    return _startDate != null &&
        _endDate != null &&
        _selectedRoomType != null &&
        _selectedPetIds.isNotEmpty;
  }

  CustomerCampaignBookingSnapshot _campaignBookingSnapshot(
    Map<String, dynamic> shop,
  ) {
    if (!_campaignSelectionComplete) {
      return const CustomerCampaignBookingSnapshot(selectionComplete: false);
    }
    final Map<String, dynamic> discountInfo = _calculateDiscountInfo(shop);
    final String campaignId = (discountInfo['discountCampaignId'] ?? '')
        .toString()
        .trim();
    final int discountAmount = (discountInfo['discountAmount'] ?? 0) is num
        ? (discountInfo['discountAmount'] as num).toInt()
        : 0;
    final bool blocked =
        (discountInfo['campaignBlockedBySpecialDate'] ?? false) == true;
    final Set<String> eligible = <String>{};
    if (!blocked &&
        _startDate != null &&
        _endDate != null &&
        _selectedRoomType != null) {
      final String roomTypeId =
          (_selectedRoomType?['id'] ?? _selectedRoomType?['roomTypeId'] ?? '')
              .toString()
              .trim();
      final int baseRoomTotal = (discountInfo['baseRoomTotal'] ?? 0) is num
          ? (discountInfo['baseRoomTotal'] as num).toInt()
          : 0;
      final int surchargeAmount =
          (discountInfo['specialDateSurchargeAmount'] ?? 0) is num
          ? (discountInfo['specialDateSurchargeAmount'] as num).toInt()
          : 0;
      final int petTotal = (discountInfo['petTotal'] ?? 0) is num
          ? (discountInfo['petTotal'] as num).toInt()
          : 0;
      final int baseSubtotal = (discountInfo['baseSubtotal'] ?? 0) is num
          ? (discountInfo['baseSubtotal'] as num).toInt()
          : 0;
      final int extraServiceTotal = (baseSubtotal - baseRoomTotal - petTotal)
          .clamp(0, baseSubtotal)
          .toInt();
      final List<DiscountCampaignCalculationResult> results =
          DiscountCampaignCalculator.calculateEligibleCampaigns(
            campaigns: _enabledCampaigns,
            input: DiscountCampaignCalculationInput(
              checkInDate: _startDate!,
              checkOutDate: _endDate!,
              roomTypeId: roomTypeId,
              roomAmount: baseRoomTotal + surchargeAmount,
              petAmount: petTotal,
              extraServiceAmount: extraServiceTotal,
              isFirstBooking: !_firstBookingLoading && _isFirstBooking,
              memberJoinedAt: _memberJoinedAt,
              memberCampaignUsage: _memberCampaignUsage,
              memberCampaignUsedNights: _memberCampaignUsedNights,
            ),
          );
      for (final DiscountCampaignCalculationResult result in results) {
        eligible.add(result.campaign.id);
      }
    }
    return CustomerCampaignBookingSnapshot(
      selectionComplete: true,
      appliedCampaignId: campaignId,
      appliedDiscountAmount: discountAmount,
      eligibleCampaignIds: eligible,
    );
  }

  void _openCampaignsPage(Map<String, dynamic> shop) {
    Navigator.of(context).push(
      storefrontPageRoute<void>(
        context,
        builder: (_) => ShopAnnouncementPage(
          shopId: widget.shopId,
          theme: widget.theme,
          initialSection: ShopAnnouncementSection.campaigns,
          returnToBookingOnReserve: true,
          bookingSnapshot: _campaignBookingSnapshot(shop),
          memberJoinedAt: _memberJoinedAt,
          isFirstBooking: !_firstBookingLoading && _isFirstBooking,
          memberCampaignUsedNights: _memberCampaignUsedNights,
        ),
      ),
    );
  }

  DiscountCampaignModel? _findCampaignById(String campaignId) {
    for (final DiscountCampaignModel campaign in _enabledCampaigns) {
      if (campaign.id == campaignId) {
        return campaign;
      }
    }

    return null;
  }

  Widget _buildCurrentCampaignCard(Map<String, dynamic> shop) {
    if (_selectedRoomType == null ||
        _startDate == null ||
        _endDate == null ||
        _campaignsLoading ||
        _firstBookingLoading) {
      return const SizedBox.shrink();
    }

    final Map<String, dynamic> discountInfo = _calculateDiscountInfo(shop);
    final String campaignId = (discountInfo['discountCampaignId'] ?? '')
        .toString()
        .trim();
    final DiscountCampaignModel? campaign = campaignId.isEmpty
        ? null
        : _findCampaignById(campaignId);

    return BookingCurrentCampaignCard(
      theme: widget.theme,
      discountInfo: discountInfo,
      campaign: campaign,
      onShowDetail: (DiscountCampaignModel selected) {
        showBookingCampaignDetailSheet(context: context, campaign: selected);
      },
    );
  }

  Map<String, dynamic> _calculateDiscountInfo(Map<String, dynamic>? shop) {
    final priceParts = BookingSummaryHelper.calculatePriceParts(
      dailyCareAmount: _dailyCareQuote()?.amount ?? 0,
      selectedRoomType: _selectedRoomType!,
      nights: _nights,
      selectedPetIds: _selectedPetIds,
      selectedTimeAddon: _selectedTimeAddon,
      selectedDepartureAddon: _selectedDepartureAddon,
      selectedValueServices: _selectedValueServices,
      selectedCustomServices: _selectedCustomServices,
      selectedDailyTimedServices: _selectedDailyTimedServices,
      addonData: _addonData,
    );

    final int baseRoomTotal = (priceParts['roomTotal'] ?? 0).toInt();
    final int petTotal = (priceParts['petTotal'] ?? 0).toInt();
    final int baseSubtotal = (priceParts['subtotal'] ?? 0).toInt();

    final int extraServiceTotal = (baseSubtotal - baseRoomTotal - petTotal)
        .clamp(0, baseSubtotal)
        .toInt();

    int specialDateSurchargeAmount = 0;
    List<Map<String, dynamic>> specialDateSurchargeDetails =
        <Map<String, dynamic>>[];

    bool campaignBlockedBySpecialDate = false;
    bool couponBlockedBySpecialDate = false;

    final String roomTypeId =
        (_selectedRoomType?['id'] ?? _selectedRoomType?['roomTypeId'] ?? '')
            .toString()
            .trim();

    if (!_specialDateSurchargesLoading &&
        _startDate != null &&
        _endDate != null &&
        _enabledSpecialDateSurcharges.isNotEmpty) {
      final SpecialDateSurchargeCalculationResult surchargeResult =
          SpecialDateSurchargeCalculator.calculate(
            checkInDate: _startDate!,
            checkOutDate: _endDate!,
            roomTypeId: roomTypeId,
            surcharges: _enabledSpecialDateSurcharges,
          );
      specialDateSurchargeAmount = surchargeResult.totalAmount;
      campaignBlockedBySpecialDate = surchargeResult.nightDetails.any(
        (SpecialDateSurchargeNightDetail detail) => detail.surcharges.any(
          (SpecialDateSurchargeModel surcharge) =>
              !surcharge.allowCampaignDiscount,
        ),
      );
      couponBlockedBySpecialDate = surchargeResult.nightDetails.any(
        (SpecialDateSurchargeNightDetail detail) => detail.surcharges.any(
          (SpecialDateSurchargeModel surcharge) => !surcharge.allowCoupon,
        ),
      );
      specialDateSurchargeDetails = surchargeResult.nightDetails
          .where(
            (SpecialDateSurchargeNightDetail detail) => detail.hasSurcharge,
          )
          .map((SpecialDateSurchargeNightDetail detail) {
            return <String, dynamic>{
              'date': _formatDate(detail.stayDate),
              'amount': detail.amount,
              'items': detail.surcharges.map((
                SpecialDateSurchargeModel surcharge,
              ) {
                return <String, dynamic>{
                  'id': surcharge.id,
                  'name': surcharge.name,
                  'amountPerNight': surcharge.amountPerNight,
                  'allowCampaignDiscount': surcharge.allowCampaignDiscount,
                  'allowCoupon': surcharge.allowCoupon,
                  'roomTypeIds': List<String>.from(surcharge.roomTypeIds),
                };
              }).toList(),
            };
          })
          .toList();
    }

    /// 價格順序：
    /// 原始房價 → 特殊日期加價 → Campaign → 優惠券
    final int roomTotal = baseRoomTotal + specialDateSurchargeAmount;
    final int originalTotal = baseSubtotal + specialDateSurchargeAmount;

    if (!campaignBlockedBySpecialDate &&
        !_campaignsLoading &&
        _enabledCampaigns.isNotEmpty &&
        _startDate != null &&
        _endDate != null &&
        _selectedRoomType != null) {
      final DiscountCampaignCalculationResult? bestCampaign =
          DiscountCampaignCalculator.findBestCampaign(
            campaigns: _enabledCampaigns,
            input: DiscountCampaignCalculationInput(
              checkInDate: _startDate!,
              checkOutDate: _endDate!,
              roomTypeId: roomTypeId,
              roomAmount: roomTotal,
              petAmount: petTotal,
              extraServiceAmount: extraServiceTotal,
              isFirstBooking: !_firstBookingLoading && _isFirstBooking,

              /// 👤 會員加入目前店家的時間
              memberJoinedAt: _memberJoinedAt,

              memberCampaignUsage: _memberCampaignUsage,
              memberCampaignUsedNights: _memberCampaignUsedNights,

              // 尚未建立 Google 評論驗證，因此先固定為 false。
              hasVerifiedGoogleReview: false,
            ),
          );

      if (bestCampaign != null) {
        final DiscountCampaignModel campaign = bestCampaign.campaign;
        final int discountAmount = bestCampaign.discountAmount;
        final int finalTotal = (originalTotal - discountAmount)
            .clamp(0, originalTotal)
            .toInt();

        String discountBase;

        switch (campaign.applyTarget) {
          case DiscountApplyTarget.room:
            discountBase = 'room';

          case DiscountApplyTarget.roomAndPet:
            discountBase = 'room_pet';

          case DiscountApplyTarget.total:
            discountBase = 'total';
        }

        return <String, dynamic>{
          'originalTotal': originalTotal,
          'baseSubtotal': baseSubtotal,
          'baseRoomTotal': baseRoomTotal,
          'petTotal': petTotal,
          'specialDateSurchargeAmount': specialDateSurchargeAmount,
          'specialDateSurchargeDetails': specialDateSurchargeDetails,
          'campaignBlockedBySpecialDate': campaignBlockedBySpecialDate,
          'couponBlockedBySpecialDate': couponBlockedBySpecialDate,
          'discountPercent': campaign.valueType == DiscountValueType.percent
              ? campaign.discountValue.toInt()
              : 0,
          'discountAmount': discountAmount,
          'discountUsedNights': bestCampaign.discountUsedNights,
          'remainingDiscountNights':
              campaign.type == DiscountCampaignType.newMember
              ? (DiscountCampaignCalculator.remainingNewMemberDiscountNights(
                          campaign: campaign,
                          input: DiscountCampaignCalculationInput(
                            checkInDate: _startDate!,
                            checkOutDate: _endDate!,
                            roomTypeId: roomTypeId,
                            roomAmount: roomTotal,
                            petAmount: petTotal,
                            extraServiceAmount: extraServiceTotal,
                            isFirstBooking:
                                !_firstBookingLoading && _isFirstBooking,
                            memberJoinedAt: _memberJoinedAt,
                            memberCampaignUsage: _memberCampaignUsage,
                            memberCampaignUsedNights: _memberCampaignUsedNights,
                            hasVerifiedGoogleReview: false,
                          ),
                        ) -
                        bestCampaign.discountUsedNights)
                    .clamp(0, campaign.newMemberDiscountNights)
                    .toInt()
              : 0,
          'discountMinNights': campaign.minimumNights,
          'discountBase': discountBase,
          'finalTotal': finalTotal,

          // 新優惠額外資料，之後會寫入 booking。
          'discountCampaignId': campaign.id,
          'discountCampaignName': campaign.name,
          'discountCampaignDescription': campaign.description.trim(),
          'discountCampaignType': campaign.type.name,
          'discountValueType': campaign.valueType.name,
          'discountValue': campaign.discountValue,
          'discountApplyTarget': campaign.applyTarget.name,
          'allowCouponTogether': campaign.allowCouponTogether,
        };
      }
    }

    /// 沒有符合新的優惠活動時，不再套用舊版 discountSetting。
    ///
    /// 之後所有自動折扣統一由 DiscountCampaign 系統處理。
    return <String, dynamic>{
      'originalTotal': originalTotal,
      'baseSubtotal': baseSubtotal,
      'baseRoomTotal': baseRoomTotal,
      'petTotal': petTotal,
      'specialDateSurchargeAmount': specialDateSurchargeAmount,
      'specialDateSurchargeDetails': specialDateSurchargeDetails,
      'campaignBlockedBySpecialDate': campaignBlockedBySpecialDate,
      'couponBlockedBySpecialDate': couponBlockedBySpecialDate,
      'discountPercent': 0,
      'discountAmount': 0,
      'discountUsedNights': 0,
      'remainingDiscountNights': 0,
      'discountMinNights': 0,
      'discountBase': '',
      'finalTotal': originalTotal,
      'discountCampaignId': '',
      'discountCampaignName': '',
      'discountCampaignDescription': '',
      'discountCampaignType': '',
      'discountValueType': '',
      'discountValue': 0,
      'discountApplyTarget': '',
      'allowCouponTogether': false,
    };
  }
}
