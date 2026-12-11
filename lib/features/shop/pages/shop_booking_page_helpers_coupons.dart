part of 'shop_booking_page.dart';

extension _ShopBookingPageCoupons on _ShopBookingPageState {
  Widget _buildMemberCouponSection() {
    final MemberCouponModel? selectedCoupon = _selectedMemberCoupon;
    final Map<String, dynamic> discountInfo = _calculateDiscountInfo(
      _currentShopData,
    );
    final bool couponBlockedBySpecialDate =
        (discountInfo['couponBlockedBySpecialDate'] ?? false) == true;
    final String? unavailableReason = selectedCoupon == null
        ? null
        : _memberCouponUnavailableReason(selectedCoupon);
    final int couponDiscountAmount = selectedCoupon == null
        ? 0
        : (_calculateMemberCouponInfo(
                    _currentShopData,
                  )['couponDiscountAmount'] ??
                  0)
              .toInt();

    return BookingMemberCouponSection(
      theme: _suiteTheme(_currentShopData),
      selectedCoupon: selectedCoupon,
      availableCoupons: _availableMemberCoupons,
      loading: _memberCouponsLoading,
      couponBlockedBySpecialDate: couponBlockedBySpecialDate,
      unavailableReason: unavailableReason,
      couponDiscountAmount: couponDiscountAmount,
      onClear: () {
        _updateSplitState(() {
          _selectedMemberCoupon = null;
        });
      },
      onPick: _showMemberCouponPicker,
    );
  }

  Future<void> _showMemberCouponPicker() async {
    final MemberCouponModel? result = await showBookingMemberCouponPicker(
      context: context,
      theme: _suiteTheme(_currentShopData),
      coupons: _availableMemberCoupons,
      selectedCoupon: _selectedMemberCoupon,
    );

    if (result == null || !mounted) {
      return;
    }

    final String? unavailableReason = _memberCouponUnavailableReason(result);

    if (unavailableReason != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(unavailableReason)));
      return;
    }

    _updateSplitState(() {
      _selectedMemberCoupon = result;
    });
  }

  String? _memberCouponUnavailableReason(MemberCouponModel coupon) {
    if (!coupon.canUseNow) {
      return '這張優惠券目前無法使用';
    }

    if (_selectedRoomType == null) {
      return '請先選擇房型';
    }

    final String selectedRoomTypeId =
        (_selectedRoomType!['id'] ?? _selectedRoomType!['roomTypeId'] ?? '')
            .toString()
            .trim();

    if (coupon.roomTypeIds.isNotEmpty &&
        !coupon.roomTypeIds.contains(selectedRoomTypeId)) {
      return '這張優惠券不適用目前選擇的房型';
    }

    final Map<String, dynamic> campaignInfo = _calculateDiscountInfo(
      _currentShopData,
    );

    final bool couponBlockedBySpecialDate =
        (campaignInfo['couponBlockedBySpecialDate'] ?? false) == true;

    if (couponBlockedBySpecialDate) {
      return '目前住宿日期包含不可使用優惠券的特殊日期';
    }

    final int originalTotal = (campaignInfo['originalTotal'] ?? 0).toInt();

    if (coupon.minimumAmount > 0 && originalTotal < coupon.minimumAmount) {
      return '此優惠券最低消費為 NT\$ ${coupon.minimumAmount}';
    }
    final int campaignDiscountAmount = (campaignInfo['discountAmount'] ?? 0)
        .toInt();

    final bool campaignAllowCouponTogether =
        (campaignInfo['allowCouponTogether'] ?? false) == true;

    if (campaignDiscountAmount > 0 && !campaignAllowCouponTogether) {
      return '目前套用的自動優惠活動不可搭配會員優惠券';
    }

    return null;
  }

  Map<String, dynamic> _calculateMemberCouponInfo(Map<String, dynamic>? shop) {
    final Map<String, dynamic> campaignInfo = _calculateDiscountInfo(shop);

    final int campaignFinalTotal = (campaignInfo['finalTotal'] ?? 0).toInt();

    final MemberCouponModel? coupon = _selectedMemberCoupon;

    if (coupon == null || campaignFinalTotal <= 0) {
      return <String, dynamic>{
        ...campaignInfo,
        'couponId': '',
        'couponName': '',
        'couponType': '',
        'couponDiscountAmount': 0,
        'finalTotalAfterCoupon': campaignFinalTotal,
      };
    }

    final String? unavailableReason = _memberCouponUnavailableReason(coupon);

    if (unavailableReason != null) {
      return <String, dynamic>{
        ...campaignInfo,
        'couponId': '',
        'couponName': '',
        'couponType': '',
        'couponDiscountAmount': 0,
        'finalTotalAfterCoupon': campaignFinalTotal,
      };
    }

    final int baseRoomTotal = (campaignInfo['baseRoomTotal'] ?? 0).toInt();

    final int petTotal = (campaignInfo['petTotal'] ?? 0).toInt();

    final int specialDateSurchargeAmount =
        (campaignInfo['specialDateSurchargeAmount'] ?? 0).toInt();

    final int roomDiscountBase = baseRoomTotal + specialDateSurchargeAmount;

    final int roomAndPetDiscountBase = roomDiscountBase + petTotal;

    final int campaignDiscountAmount = (campaignInfo['discountAmount'] ?? 0)
        .toInt();

    final String campaignDiscountBase = (campaignInfo['discountBase'] ?? '')
        .toString();

    int remainingRoomDiscountBase = roomDiscountBase;
    int remainingRoomAndPetDiscountBase = roomAndPetDiscountBase;

    if (campaignDiscountAmount > 0) {
      switch (campaignDiscountBase) {
        case 'room':
          remainingRoomDiscountBase =
              (roomDiscountBase - campaignDiscountAmount).clamp(
                0,
                roomDiscountBase,
              );

          remainingRoomAndPetDiscountBase =
              remainingRoomDiscountBase + petTotal;

        case 'room_pet':
          remainingRoomAndPetDiscountBase =
              (roomAndPetDiscountBase - campaignDiscountAmount).clamp(
                0,
                roomAndPetDiscountBase,
              );

          remainingRoomDiscountBase = remainingRoomAndPetDiscountBase.clamp(
            0,
            roomDiscountBase,
          );

        case 'total':
          // Campaign 是折整單時，無法精準拆回房價占比。
          // 為避免 Coupon 對同一筆金額重複折扣，
          // 這裡最多只能折 Campaign 後剩餘總額。
          remainingRoomDiscountBase = roomDiscountBase.clamp(
            0,
            campaignFinalTotal,
          );

          remainingRoomAndPetDiscountBase = roomAndPetDiscountBase.clamp(
            0,
            campaignFinalTotal,
          );

        default:
          break;
      }
    }

    final int couponDiscountBase;

    switch (coupon.applyTarget) {
      case MemberCouponApplyTarget.room:
        couponDiscountBase = remainingRoomDiscountBase.clamp(
          0,
          campaignFinalTotal,
        );

      case MemberCouponApplyTarget.roomAndPet:
        couponDiscountBase = remainingRoomAndPetDiscountBase.clamp(
          0,
          campaignFinalTotal,
        );

      case MemberCouponApplyTarget.total:
        couponDiscountBase = campaignFinalTotal;

      case MemberCouponApplyTarget.service:
        couponDiscountBase = 0;
    }

    int couponDiscountAmount = 0;

    switch (coupon.type) {
      case MemberCouponType.fixedAmount:
        couponDiscountAmount = coupon.discountValue.toInt().clamp(
          0,
          couponDiscountBase,
        );

      case MemberCouponType.percent:
        couponDiscountAmount = (couponDiscountBase * coupon.discountValue / 100)
            .round()
            .clamp(0, couponDiscountBase);

        if (coupon.maximumDiscountAmount > 0 &&
            couponDiscountAmount > coupon.maximumDiscountAmount) {
          couponDiscountAmount = coupon.maximumDiscountAmount;
        }

        couponDiscountAmount = couponDiscountAmount.clamp(
          0,
          campaignFinalTotal,
        );

      case MemberCouponType.freeStay:
        final Map<String, dynamic> priceParts =
            BookingSummaryHelper.calculatePriceParts(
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

        final int specialDateSurchargeAmount =
            (campaignInfo['specialDateSurchargeAmount'] ?? 0).toInt();

        final int roomTotal = baseRoomTotal + specialDateSurchargeAmount;

        if (_nights > 0 && roomTotal > 0) {
          final int usableFreeNights = coupon.freeStayNights.clamp(0, _nights);

          final double averageRoomPricePerNight = roomTotal / _nights;

          couponDiscountAmount = (averageRoomPricePerNight * usableFreeNights)
              .round()
              .clamp(0, campaignFinalTotal);
        }

      case MemberCouponType.freeService:
        final String couponServiceId = coupon.serviceId.trim();

        if (couponServiceId.isEmpty) {
          couponDiscountAmount = 0;
          break;
        }

        if (coupon.serviceCategory == CouponServiceCategory.value) {
          final Map<String, dynamic> selectedService = _selectedValueServices
              .firstWhere((Map<String, dynamic> item) {
                return (item['id'] ?? '').toString().trim() == couponServiceId;
              }, orElse: () => <String, dynamic>{});

          couponDiscountAmount = ((selectedService['price'] ?? 0) as num)
              .toInt()
              .clamp(0, campaignFinalTotal);
        } else if (coupon.serviceCategory == CouponServiceCategory.custom) {
          final List<Map<String, dynamic>> customServices =
              List<Map<String, dynamic>>.from(
                _addonData?['customServices'] ?? <dynamic>[],
              );

          final Map<String, dynamic> matchedService = customServices.firstWhere(
            (Map<String, dynamic> item) {
              return (item['id'] ?? '').toString().trim() == couponServiceId;
            },
            orElse: () => <String, dynamic>{},
          );

          final String serviceName = (matchedService['name'] ?? '')
              .toString()
              .trim();

          final int servicePrice = ((matchedService['price'] ?? 0) as num)
              .toInt();

          final int selectedPetCount =
              _selectedCustomServices[serviceName]?.length ?? 0;

          couponDiscountAmount = (servicePrice * selectedPetCount).clamp(
            0,
            campaignFinalTotal,
          );
        }
    }

    final int finalTotalAfterCoupon =
        (campaignFinalTotal - couponDiscountAmount).clamp(
          0,
          campaignFinalTotal,
        );

    return <String, dynamic>{
      ...campaignInfo,
      'couponId': coupon.id,
      'couponName': coupon.name,
      'couponType': coupon.type.name,
      'couponDiscountAmount': couponDiscountAmount,
      'finalTotalAfterCoupon': finalTotalAfterCoupon,
    };
  }
}
