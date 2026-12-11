part of 'shop_booking_page.dart';

extension _ShopBookingPagePricing on _ShopBookingPageState {
  int get _nights {
    if (_startDate == null || _endDate == null) return 0;
    return BookingService.instance.calculateNights(
      startDate: _startDate!,
      endDate: _endDate!,
    );
  }

  bool get _canShowFormFields {
    return _startDate != null && _endDate != null;
  }

  String? _expiredCustomerSchedule() {
    if (CustomerScheduleCutoff.expiredServices(
      _selectedDailyTimedServices,
      _addonData,
    ).isNotEmpty) {
      return '已選的陪玩／服務時段已過，請返回加購服務移除後再繼續';
    }
    return CustomerScheduleCutoff.expiredMedication(
      medList(_medicationRequest['preferences']),
    );
  }

  int get _selectedAddonCount {
    return BookingAddonsHelper.selectedItemCount(
      selectedTimeAddon: _selectedTimeAddon,
      selectedDepartureAddon: _selectedDepartureAddon,
      selectedValueServices: _selectedValueServices,
      selectedCustomServices: _selectedCustomServices,
      selectedDailyTimedServices: _selectedDailyTimedServices,
    );
  }

  int _addonTotalAmount() {
    final Map<String, int> parts = BookingSummaryHelper.calculatePriceParts(
      selectedRoomType:
          _selectedRoomType ??
          const <String, dynamic>{'price': 0, 'extraPrice': 0},
      nights: _nights,
      selectedPetIds: _selectedPetIds,
      selectedTimeAddon: _selectedTimeAddon,
      selectedDepartureAddon: _selectedDepartureAddon,
      selectedValueServices: _selectedValueServices,
      selectedCustomServices: _selectedCustomServices,
      selectedDailyTimedServices: _selectedDailyTimedServices,
      addonData: _addonData,
      dailyCareAmount: _dailyCareQuote()?.amount ?? 0,
    );
    return parts['addonTotal'] ?? 0;
  }

  DailyCareEntitlement? _dailyCareQuote() {
    try {
      return _dailyCareQuoteForSubmit();
    } catch (error) {
      debugPrint('計算住宿照護加購失敗：$error');
      return null;
    }
  }

  DailyCareEntitlement _dailyCareQuoteForSubmit() {
    return DailyCareEntitlementMath.resolve(
      setting: _dailyCareSetting,
      isDaycare: false,
      shopDaycareOn: true,
      offerId: (_selectedRoomType?['id'] ?? '').toString(),
      offerName: (_selectedRoomType?['name'] ?? '').toString(),
      purchaseAddon:
          _selectedDailyCareAddonId != null &&
          _selectedDailyCareAddonId!.isNotEmpty,
      nights: _nights,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  int _couponTotal(Map<String, dynamic> shop) {
    return (_calculateMemberCouponInfo(shop)['finalTotalAfterCoupon'] ?? 0)
        .toInt();
  }

  int _payableTotal(Map<String, dynamic> shop) {
    return PointSettingModel.payableAfterPoints(
      afterCoupon: _couponTotal(shop),
      pointAmount: _pointDiscountNtd,
    );
  }

  int? _medicationEstimate(Map<String, dynamic> shop) =>
      medicationPreferenceAmount(
        medMap(shop['medicationSetting']),
        medList(_medicationRequest['preferences']),
        _nights,
      );

  int _advanceMedicationAmount(Map<String, dynamic> shop) =>
      medicationCollectsAdvance(medMap(shop['medicationSetting']))
      ? _medicationEstimate(shop) ?? 0
      : 0;

  int _initialPaymentTotal(Map<String, dynamic> shop) =>
      _payableTotal(shop) + _advanceMedicationAmount(shop);

  int _estimatedTotal(Map<String, dynamic> shop) {
    final base = _selectedRoomType == null
        ? _addonTotalAmount()
        : _payableTotal(shop);
    return base + (_medicationEstimate(shop) ?? 0);
  }
}
