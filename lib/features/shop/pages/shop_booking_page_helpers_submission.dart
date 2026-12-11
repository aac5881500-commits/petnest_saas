part of 'shop_booking_page.dart';

extension _ShopBookingPageSubmission on _ShopBookingPageState {
  bool _canSubmit(List<String> serviceTypes) {
    return !_submitting &&
        !_checkingRange &&
        _rangeChecked &&
        _rangeBookable &&
        _startDate != null &&
        _endDate != null &&
        serviceTypes.isNotEmpty;
  }

  /// 🔒 建立目前預約內容的簡易簽章
  ///
  /// 內容相同時沿用原 requestId；
  /// 日期、房型、寵物、服務或資料改變時，改用新的 requestId。
  String _buildBookingRequestSignature({
    required String address,
    required String emergencyName,
    required String emergencyPhone,
    required String relation,
    required String emergencyAddress,
    required String phone2,
    required int depositAmount,
    required String paymentMethod,
    required String payAmountType,
    required Map<String, dynamic> medicationRequest,
  }) {
    final List<String> sortedPetIds = List<String>.from(_selectedPetIds)
      ..sort();

    final List<String> valueServices = _selectedValueServices.map((
      Map<String, dynamic> item,
    ) {
      return [
        (item['id'] ?? '').toString(),
        (item['name'] ?? '').toString(),
        (item['price'] ?? 0).toString(),
      ].join(':');
    }).toList()..sort();

    final List<String> customServices = _selectedCustomServices.entries.map((
      MapEntry<String, List<String>> entry,
    ) {
      final List<String> petIds = List<String>.from(entry.value)..sort();
      return '${entry.key}:${petIds.join(",")}';
    }).toList()..sort();

    return [
      widget.shopId,
      _startDate?.toIso8601String() ?? '',
      _endDate?.toIso8601String() ?? '',
      (_selectedRoomType?['id'] ??
              _selectedRoomType?['roomTypeId'] ??
              _selectedRoomType?['name'] ??
              '')
          .toString(),
      _selectedServiceType ?? '',
      sortedPetIds.join(','),
      valueServices.join('|'),
      customServices.join('|'),
      _selectedDailyTimedServices.toString(),
      jsonEncode(medicationRequest),
      for (final option in [_selectedTimeAddon, _selectedDepartureAddon])
        (option?['id'] ?? option?['label'] ?? '').toString(),
      _selectedMemberCoupon?.id ?? '',
      _customerNameController.text.trim(),
      _customerPhoneController.text.trim(),
      _noteController.text.trim(),
      address.trim(),
      emergencyName.trim(),
      emergencyPhone.trim(),
      relation.trim(),
      emergencyAddress.trim(),
      phone2.trim(),
      depositAmount.toString(),
      paymentMethod,
      payAmountType,
    ].join('||');
  }

  Future<void> _submitBooking(
    Map<String, dynamic> shop, {
    String address = '',
    String emergencyName = '',
    String emergencyPhone = '',
    String relation = '',
    String emergencyAddress = '',
    String phone2 = '',
    int depositAmount = 0,
    String paymentMethod = '',
    String payAmountType = '',
    TermsConsentSnapshot? termsConsent,
    CustomFormAnswerSnapshot? customFormAnswers,
    Map<String, dynamic> petFormAnswersByPetId = const <String, dynamic>{},
    Map<String, dynamic> medicationRequest = const <String, dynamic>{},
  }) async {
    debugPrint('[BookingSubmit] 11 parent submit entered');
    final expiredIssue = _expiredCustomerSchedule();
    if (expiredIssue != null) {
      _showSnackBar(expiredIssue);
      return;
    }
    if (_submitting) {
      debugPrint('[BookingSubmit] 03 local submitting locked');
      return;
    }

    final FormState? formState = _formKey.currentState;
    if (formState != null && !formState.validate()) {
      debugPrint('[BookingSubmit] 09 local Form validation failed');
      _showSnackBar('請完整填寫預約資料');
      return;
    }

    if (_startDate == null || _endDate == null) {
      _showSnackBar('請先選擇入住與退房日期');
      return;
    }

    if (_nights <= 0) {
      _showSnackBar('退房日必須晚於入住日');
      return;
    }

    if (_selectedServiceType == null || _selectedServiceType!.isEmpty) {
      _showSnackBar('請選擇服務類型');
      return;
    }

    if (_selectedRoomType == null) {
      _showSnackBar('請先選擇房型');
      return;
    }

    if (_selectedPetIds.isEmpty) {
      _showSnackBar('請選擇入住寵物');
      return;
    }

    final MemberCouponModel? selectedCoupon = _selectedMemberCoupon;

    if (selectedCoupon != null) {
      final String? couponUnavailableReason = _memberCouponUnavailableReason(
        selectedCoupon,
      );

      if (couponUnavailableReason != null) {
        _showSnackBar(
          '「${selectedCoupon.name}」目前無法使用：$couponUnavailableReason\n'
          '請取消使用、改選其他優惠券，或調整預約條件後再送出。',
        );
        return;
      }
    }

    final bool depositEnabled = shop['depositEnabled'] == true;

    final String resolvedPayAmountType =
        depositEnabled && payAmountType == PaymentAmountType.deposit
        ? PaymentAmountType.deposit
        : PaymentAmountType.full;

    final String currentRequestSignature = _buildBookingRequestSignature(
      address: address,
      emergencyName: emergencyName,
      emergencyPhone: emergencyPhone,
      relation: relation,
      emergencyAddress: emergencyAddress,
      phone2: phone2,
      depositAmount: depositAmount,
      paymentMethod: paymentMethod,
      payAmountType: resolvedPayAmountType,
      medicationRequest: medicationRequest,
    );

    _updateSplitState(() {
      _submitting = true;

      /// 預約內容有改變時，視為新的送出請求
      if (_bookingRequestSignature != currentRequestSignature) {
        _bookingRequestId = FirebaseFirestore.instance
            .collection('bookings')
            .doc()
            .id;

        _bookingRequestSignature = currentRequestSignature;
      }

      /// 同一內容重試時沿用原本 ID
      _bookingRequestId ??= FirebaseFirestore.instance
          .collection('bookings')
          .doc()
          .id;

      _bookingRequestSignature ??= currentRequestSignature;
    });

    String? createdBookingId;

    try {
      final discountInfo = _calculateMemberCouponInfo(shop);

      debugPrint(
        '[BookingSubmit] 12 creating booking requestId=$_bookingRequestId coupon=${selectedCoupon?.id ?? ''}',
      );
      if (selectedCoupon != null) {
        debugPrint(
          '[BookingSubmit] start handling coupon ${selectedCoupon.id}',
        );
      }
      // Balance listeners can reset the point preview as soon as points are
      // deducted. Keep the submitted amount until the saved order is read.
      int confirmedTotal = _initialPaymentTotal(shop);
      createdBookingId = await BookingSubmitHelper.submitBooking(
        shopId: widget.shopId,
        customerName: _customerNameController.text,
        customerPhone: _customerPhoneController.text,
        selectedPetIds: _selectedPetIds,
        pets: _pets,
        selectedRoomType: _selectedRoomType!,
        selectedServiceType: _selectedServiceType!,
        startDate: _startDate!,
        endDate: _endDate!,
        nights: _nights,
        note: _noteController.text,
        totalPrice: _couponTotal(shop),

        originalTotal: discountInfo['originalTotal'] ?? 0,
        specialDateSurchargeAmount:
            (discountInfo['specialDateSurchargeAmount'] ?? 0).toInt(),

        specialDateSurchargeDetails: List<Map<String, dynamic>>.from(
          discountInfo['specialDateSurchargeDetails'] ?? const <dynamic>[],
        ),
        discountAmount: discountInfo['discountAmount'] ?? 0,
        discountUsedNights: discountInfo['discountUsedNights'] ?? 0,
        discountPercent: discountInfo['discountPercent'] ?? 0,
        discountMinNights: discountInfo['discountMinNights'] ?? 0,
        discountBase: (discountInfo['discountBase'] ?? '').toString(),
        discountCampaignId: (discountInfo['discountCampaignId'] ?? '')
            .toString(),

        discountCampaignName: (discountInfo['discountCampaignName'] ?? '')
            .toString(),

        discountCampaignDescription:
            (discountInfo['discountCampaignDescription'] ?? '').toString(),

        discountCampaignType: (discountInfo['discountCampaignType'] ?? '')
            .toString(),

        discountValueType: (discountInfo['discountValueType'] ?? '').toString(),

        discountValue: (discountInfo['discountValue'] ?? 0) as num,

        allowCouponTogether: BookingAddonsHelper.parseBool(
          discountInfo['allowCouponTogether'],
        ),

        couponId: (discountInfo['couponId'] ?? '').toString(),
        couponName: (discountInfo['couponName'] ?? '').toString(),
        couponType: (discountInfo['couponType'] ?? '').toString(),
        couponDiscountAmount: (discountInfo['couponDiscountAmount'] ?? 0)
            .toInt(),
        requestedPoints: _requestedPoints,

        addons: _buildAddonsData(),
        dailyCareEntitlement: _dailyCareQuoteForSubmit().toMap(),
        address: address,
        emergencyName: emergencyName,
        emergencyPhone: emergencyPhone,
        relation: relation,
        emergencyAddress: emergencyAddress,
        phone2: phone2,
        depositAmount: depositAmount,
        paymentMethod: paymentMethod,
        payAmountType: resolvedPayAmountType,

        /// 🔒 同一次送出固定使用同一個訂單文件 ID
        requestId: _bookingRequestId!,
        termsConsent: termsConsent,
        customFormAnswers: customFormAnswers,
        petFormAnswersByPetId: petFormAnswersByPetId,
        medicationRequest: medicationRequest,
      );
      Map<String, dynamic>? savedBooking;
      try {
        final saved = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(createdBookingId)
            .get();
        savedBooking = saved.data();
        final savedTotal = savedBooking?['totalPrice'];
        if (savedTotal is num) confirmedTotal = savedTotal.round();
      } catch (error) {
        debugPrint('讀取已建立訂單金額失敗，沿用送出金額：$error');
      }
      debugPrint('[BookingSubmit] 13 booking created: $createdBookingId');
      if (!mounted) return;

      /// 💳 判斷是否為綠界線上付款
      /// 功能：信用卡、ATM、超商代碼會建立綠界付款，
      /// 到店付款與銀行轉帳則維持原本預約完成頁。
      final bool isEcpayPayment = BookingSubmitHelper.isEcpayPayment(
        paymentMethod,
      );

      if (isEcpayPayment) {
        debugPrint('[BookingSubmit] 14 processing payment');
        final int finalTotal = confirmedTotal;

        final int requestedAmount =
            resolvedPayAmountType == PaymentAmountType.deposit
            ? depositAmount
            : finalTotal;

        /// 🔒 每次付款建立獨立的防重複請求 ID
        final String paymentRequestId = FirebaseFirestore.instance
            .collection('payments')
            .doc()
            .id;

        final paymentResult = await PaymentFunctionService.instance
            .createPayment(
              request: CreatePaymentRequestModel(
                shopId: widget.shopId,
                bookingId: createdBookingId,
                paymentMethod: paymentMethod,
                amountType: resolvedPayAmountType,

                /// 首次預約付款只會是訂金或全額。
                paymentPurpose:
                    resolvedPayAmountType == PaymentAmountType.deposit
                    ? PaymentPurpose.deposit
                    : PaymentPurpose.full,

                amount: requestedAmount,
                requestId: paymentRequestId,
              ),
            );

        if (!mounted) return;

        if (!paymentResult.hasPaymentPage) {
          throw const PaymentFunctionException(
            code: 'missing-payment-html',
            message: '線上付款頁資料不完整，請稍後再試。',
          );
        }

        /// 🌐 開啟綠界付款頁
        Navigator.pushReplacement(
          context,
          storefrontPageRoute(
            context,
            builder: (_) => EcpayPaymentPage(
              paymentHtml: paymentResult.paymentHtml,
              paymentUrl: paymentResult.paymentUrl,
              paymentMethod: paymentResult.paymentMethod,
              paymentId: paymentResult.paymentId,
              bookingId: createdBookingId!,
            ),
          ),
        );

        return;
      }

      debugPrint('[BookingSubmit] skip ecpay paymentMethod=$paymentMethod');
      debugPrint('[BookingSubmit] 15 opening success page');
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.clearSnackBars();
      messenger?.removeCurrentSnackBar();
      Navigator.pushReplacement(
        context,
        storefrontPageRoute(
          context,
          builder: (_) => BookingSuccessPage(
            shopName: shop['name'] ?? '',
            shopId: widget.shopId,
            appearance: BookingPageAppearance.fromShop(shop),
            theme: _suiteTheme(shop),
            frontendTheme: BookingPageAppearance.frontendThemeFromShop(
              shop,
              fallback: widget.theme,
            ),
            startDate: _startDate,
            endDate: _endDate,
            petCount: _selectedPetIds.length,
            roomTypeName: _selectedRoomType?['name']?.toString(),
            totalPrice: confirmedTotal,
            bookingId: createdBookingId,
            bookingSnapshot:
                savedBooking ??
                {
                  'shopId': widget.shopId,
                  'status': 'pending',
                  'paymentMethod': paymentMethod,
                  'payAmountType': resolvedPayAmountType,
                  'depositAmount': depositAmount,
                  'totalPrice': confirmedTotal,
                },
          ),
        ),
      );
    } catch (e) {
      /// 線上付款建立失敗時保留 Booking。
      /// 一筆 Booking 可以對應多筆 Payment，付款失敗不刪除訂單。
      /// 訂單仍有效時也保留 requestId，避免重試再建立一筆。
      final String stage = e is BookingSubmitException
          ? e.stage
          : e is PaymentFunctionException
          ? 'payment_init'
          : 'submit';
      final String operation = e is BookingSubmitException
          ? e.operation
          : e is PaymentFunctionException
          ? 'PaymentFunctionService.createPayment'
          : 'BookingSubmitHelper.submitBooking';
      final String firebaseCode = e is BookingSubmitException
          ? e.firebaseCode
          : e is PaymentFunctionException
          ? e.code
          : e is FirebaseException
          ? e.code
          : '';
      BookingSubmitHelper.logStageFailure(
        stage: stage,
        operation: operation,
        error: e,
        firebaseCode: firebaseCode,
      );

      final bool keepRequest =
          e is PaymentFunctionException ||
          (e is BookingSubmitException && e.keepRequestId);
      if (!keepRequest) {
        _bookingRequestId = null;
        _bookingRequestSignature = null;
      }

      if (!mounted) return;

      final String paymentMessage = e is PaymentFunctionException
          ? e.message.trim()
          : '';
      final String message = e is PaymentFunctionException
          ? (paymentMessage.isEmpty ? '付款程序暫時無法啟動，請稍後再試。' : paymentMessage)
          : e is BookingSubmitException
          ? e.message
          : '預約送出失敗，請稍後再試。';

      _showSnackBar(message);
    } finally {
      if (mounted) {
        _updateSplitState(() {
          _submitting = false;
        });
      }
    }
  }
}
