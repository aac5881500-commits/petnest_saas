part of 'shop_booking_page.dart';

extension _ShopBookingPageSteps on _ShopBookingPageState {
  void _goToStep(int step) {
    if (step == 3) {
      final issue = _expiredCustomerSchedule();
      if (issue != null) {
        _showSnackBar(issue);
        return;
      }
    }
    if (_currentStep == 2 &&
        step == 3 &&
        _medicationFormKey.currentState?.validate() == false) {
      final medicationContext = _medicationFormKey.currentContext;
      if (medicationContext != null) {
        Scrollable.ensureVisible(
          medicationContext,
          duration: const Duration(milliseconds: 250),
        );
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請為已勾選的貓咪選擇用藥類型與時段，或取消勾選。')));
      return;
    }
    _updateSplitState(() {
      _currentStep = step.clamp(1, 3);
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  String? get _step1Hint {
    if (_startDate == null || _endDate == null) {
      return '請選擇入住與退房日期';
    }
    if (_selectedPetIds.isEmpty) {
      return '請選擇入住寵物';
    }
    return null;
  }

  String? get _step2Hint {
    if (_selectedRoomType == null) {
      return '請選擇房型';
    }
    return null;
  }

  Widget _buildStepContent({
    required Map<String, dynamic> shop,
    required bool bookingEnabled,
  }) {
    if (_currentStep == 1) {
      final hasDates = _startDate != null && _endDate != null;
      final appearance = BookingPageAppearance.fromShop(shop);
      final layoutTheme = BookingArrivalLayout.themeFor(
        appearance.style,
        appearance: appearance,
        originalTheme: BookingPageAppearance.frontendThemeFromShop(
          shop,
          fallback: widget.theme,
        ),
      );
      return BookingArrivalLayout(
        key: ValueKey('booking-arrival-${widget.shopId}'),
        style: appearance.style,
        shopName: shop['name']?.toString() ?? '貓咪旅店',
        coverUrl: shop['coverUrl']?.toString() ?? '',
        pointsRules: ShopPointRulesLink(
          shopId: widget.shopId,
          shopName: shop['name']?.toString() ?? '',
          theme: layoutTheme,
        ),
        hasDates: hasDates,
        petCount: _selectedPetIds.length,
        dateLabel: _startDate != null && _endDate != null
            ? '${_formatDate(_startDate!)} → ${_formatDate(_endDate!)}・$_nights 晚'
            : '尚未選擇入住與退房日',
        calendar: BookingInlineCalendar(
          key: ValueKey('inline-calendar-${widget.shopId}'),
          enabled: bookingEnabled,
          today: _dateOnly(DateTime.now()),
          maxDays: _toInt(shop['maxAdvanceBookingDays'], fallback: 30),
          startDate: _startDate,
          endDate: _endDate,
          loadMonth: (month) => _buildFrontCalendarPayload(
            shop: shop,
            firstDate: month,
            lastDate: DateTime(month.year, month.month + 1, 0),
          ),
          onApply: (start, end) => _updateSplitState(() {
            _resetMedicationIfDatesChanged(start, end);
            _startDate = start;
            _endDate = end;
            _selectedRoomType = null;
            _selectedDailyCareAddonId = null;
            _rangeChecked = true;
            _rangeBookable = true;
            _rangeMessage = '';
          }),
        ),
        dateSection: BookingDateSection(
          shopName: shop['name'] ?? '未命名店家',
          bookingEnabled: bookingEnabled,
          theme: layoutTheme,
          startDate: _startDate,
          endDate: _endDate,
          nights: _nights,
          onOpenCalendar: () async {
            await _openCalendarDialog(shop);
          },
        ),
        campaign: CustomerBookingCampaignTeaser(
          theme: layoutTheme,
          loading: _campaignsLoading,
          hasError: _campaignsError,
          campaigns: _enabledCampaigns,
          snapshot: _campaignBookingSnapshot(shop),
          onOpen: () => _openCampaignsPage(shop),
          onRetry: () {
            _updateSplitState(() {
              _campaignsLoading = true;
              _campaignsError = false;
            });
            _listenPublicCampaigns();
          },
        ),
        reminder: BookingThemedCard(
          theme: layoutTheme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                BookingPageAppearance.fromShop(shop).reminderTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: layoutTheme.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '訂房安全提醒',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: layoutTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '本平台僅提供預約系統服務，實際住宿與照護內容由店家負責。',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: layoutTheme.textColor.withValues(alpha: 0.75),
                ),
              ),
              if (BookingPageAppearance.fromShop(shop).note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  BookingPageAppearance.fromShop(shop).note,
                  style: TextStyle(
                    color: layoutTheme.textColor,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        petsSection: BookingPetSection(
          shopId: widget.shopId,
          enabled: hasDates,
          disabledHint: '請先選擇入住與退房日期，再選擇貓咪。',
          selectedPetIds: _selectedPetIds,
          theme: layoutTheme,
          onPetsLoaded: (pets) {
            _updateSplitState(() {
              _pets = pets;
              _selectedPetIds.removeWhere(
                (id) => !pets.any((p) => p['petId'] == id),
              );
            });
          },
          onTogglePet: (petId, value) {
            if (_startDate == null || _endDate == null) return;
            _updateSplitState(() {
              if (value) {
                _selectedPetIds.add(petId);
              } else {
                _selectedPetIds.remove(petId);
              }
              _selectedRoomType = null;
              _selectedDailyCareAddonId = null;
            });
          },
        ),
      );
    }

    if (_currentStep == 2) {
      final medicationSetting = medMap(shop['medicationSetting']);
      final serviceTheme = BookingArrivalLayout.themeFor(
        BookingPageAppearance.fromShop(shop).style,
        appearance: BookingPageAppearance.fromShop(shop),
        originalTheme: BookingPageAppearance.frontendThemeFromShop(
          shop,
          fallback: widget.theme,
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (BookingPageAppearance.fromShop(shop).style == 'cream')
            const BookingCreamHeader(
              step: 2,
              title: '挑選安心的小房間',
              subtitle: '選擇房型，再搭配貓咪喜歡的服務。',
            ),
          if (BookingPageAppearance.fromShop(shop).serviceStyle != 'original')
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              color: serviceTheme.primaryColor.withValues(alpha: .08),
              child: Text(
                '${_startDate?.month}/${_startDate?.day}—${_endDate?.month}/${_endDate?.day} · ${_selectedPetIds.length} 隻貓咪',
                style: TextStyle(
                  color: serviceTheme.textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          BookingRoomTypeSection(
            shopId: widget.shopId,
            startDate: _startDate,
            endDate: _endDate,
            selectedPetIds: _selectedPetIds,
            selectedRoomType: _selectedRoomType,
            theme: serviceTheme,
            onAdjustSelection: () => _goToStep(1),
            onSelectRoomType: (roomType) {
              _updateSplitState(() {
                _selectedRoomType = roomType;
                _selectedDailyCareAddonId = null;
              });
            },
          ),
          if (_selectedRoomType != null) ...<Widget>[
            _buildCurrentCampaignCard(shop),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '已選房型：${_selectedRoomType!['name']}',
                style: const TextStyle(
                  color: ShopFrontendTheme.successColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          BookingAddonSection(
            preventPastTimes: true,
            showAddons: _showAddons,
            addonLoading: _addonLoading,
            addonData: _addonData,
            selectedPetIds: _selectedPetIds,
            pets: _pets,
            selectedTimeAddon: _selectedTimeAddon,
            selectedDepartureAddon: _selectedDepartureAddon,
            selectedValueServices: _selectedValueServices,
            selectedCustomServices: _selectedCustomServices,
            startDate: _startDate,
            endDate: _endDate,
            selectedDailyTimedServices: _selectedDailyTimedServices,
            theme: serviceTheme,
            addonTotal: _addonTotalAmount(),
            medicationRate: medicationBookingRate(medicationSetting),
            medication:
                medicationSetting['enabled'] == true &&
                    _startDate != null &&
                    _endDate != null &&
                    _selectedPetIds.isNotEmpty
                ? Form(
                    key: _medicationFormKey,
                    child: BookingMedicationRequestSection(
                      preventPastTimes: true,
                      theme: serviceTheme,
                      pets: _pets
                          .where(
                            (pet) => _selectedPetIds.contains(medPetId(pet)),
                          )
                          .toList(),
                      setting: medicationSetting,
                      startDate: _startDate!,
                      endDate: _endDate!,
                      initial: _medicationDraft,
                      onChanged: (draft) =>
                          _updateSplitState(() => _medicationDraft = draft),
                    ),
                  )
                : null,
            onDailyTimedServicesChanged: () {
              _updateSplitState(() {});
            },
            onToggleShowAddons: () {
              _updateSplitState(() {
                _showAddons = !_showAddons;
              });
            },
            onSelectTimeAddon: (item) {
              _updateSplitState(() {
                if (BookingAddonsHelper.isDepartureTimeAddon(item)) {
                  _selectedDepartureAddon = BookingAddonsHelper.selectTimeAddon(
                    item,
                  );
                } else {
                  _selectedTimeAddon = BookingAddonsHelper.selectTimeAddon(
                    item,
                  );
                }
              });
            },
            onToggleValueService: (item) {
              _updateSplitState(() {
                final isSelected = _selectedValueServices.any(
                  (e) => e['name'] == item['name'],
                );
                if (isSelected) {
                  _selectedValueServices.removeWhere(
                    (e) => e['name'] == item['name'],
                  );
                } else {
                  _selectedValueServices.add({
                    ...item,
                    'petIds': List<String>.from(_selectedPetIds),
                  });
                }
              });
            },
            onToggleCustomService: (item) {
              _updateSplitState(() {
                final name = item['name'];
                if (_selectedCustomServices.containsKey(name)) {
                  _selectedCustomServices.remove(name);
                } else {
                  _selectedCustomServices[name] = List.from(_selectedPetIds);
                }
              });
            },
            onToggleCustomPet: (serviceName, petId, selected) {
              _updateSplitState(() {
                final selectedList = _selectedCustomServices[serviceName] ?? [];
                final newList = List<String>.from(selectedList);
                if (selected) {
                  newList.add(petId);
                } else {
                  newList.remove(petId);
                }
                _selectedCustomServices[serviceName] = newList;
              });
            },
          ),
          DailyCareUpgradeCard(
            setting: _dailyCareSetting,
            isDaycare: false,
            shopDaycareOn: true,
            offerId: (_selectedRoomType?['id'] ?? '').toString(),
            offerName: (_selectedRoomType?['name'] ?? '').toString(),
            nights: _nights,
            startDate: _startDate,
            endDate: _endDate,
            selectedPlanId: _selectedDailyCareAddonId,
            onChanged: (String? id) {
              _updateSplitState(() {
                _selectedDailyCareAddonId = id;
              });
            },
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_selectedRoomType != null &&
            _startDate != null &&
            _endDate != null) ...<Widget>[
          if (BookingPageAppearance.fromShop(shop).style == 'cream')
            const BookingCreamHeader(
              step: 3,
              title: '確認貓咪的小旅行',
              subtitle: '最後核對住宿安排與本次費用。',
            ),
          if (!const [
            'editorial',
            'cream',
          ].contains(BookingPageAppearance.fromShop(shop).style))
            _buildMemberCouponSection(),
          BookingPointsRedeemSection(
            shopId: widget.shopId,
            userId: FirebaseAuth.instance.currentUser?.uid ?? '',
            channel: 'stay',
            payableAfterCoupon: _couponTotal(shop),
            requestedPoints: _requestedPoints,
            onRequestedPointsChanged: (int value) {
              if (_requestedPoints != value) {
                _updateSplitState(() => _requestedPoints = value);
              }
            },
            onPreview: (int ntd, int used) {
              if (_pointDiscountNtd != ntd || _requestedPoints != used) {
                _updateSplitState(() {
                  _pointDiscountNtd = ntd;
                  _requestedPoints = used;
                });
              }
            },
          ),
          const SizedBox(height: 4),
          _buildBookingSummary(shop),
        ] else
          BookingThemedCard(
            theme: widget.theme,
            child: Text(
              '請先完成日期、寵物與房型選擇。',
              style: TextStyle(fontSize: 14, color: widget.theme.textColor),
            ),
          ),
      ],
    );
  }

  Widget _buildStepBottomBar({
    required Map<String, dynamic> shop,
    required List<String> serviceTypes,
  }) {
    if (_editorialActive) {
      final hint = _currentStep == 1 ? _step1Hint : _step2Hint;
      return BookingEditorialFooter(
        left: _currentStep == 1
            ? '已選 ${_selectedPetIds.length} 隻貓咪'
            : (_medicationEstimate(shop) ?? 0) > 0
            ? '預估總額（含用藥）'
            : '預估總額',
        right: _currentStep == 1
            ? '$_nights 晚住宿'
            : ShopReportFormat.money(_estimatedTotal(shop)),
        hint: hint,
        onNext: hint == null ? () => _goToStep(_currentStep + 1) : null,
      );
    }
    if (_currentStep == 1) {
      final hint = _step1Hint;
      final stepTheme = BookingArrivalLayout.themeFor(
        BookingPageAppearance.fromShop(shop).style,
        appearance: BookingPageAppearance.fromShop(shop),
        originalTheme: BookingPageAppearance.frontendThemeFromShop(
          shop,
          fallback: widget.theme,
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                hint,
                style: TextStyle(
                  fontSize: 12,
                  color: stepTheme.textColor.withValues(alpha: .7),
                ),
              ),
            ),
          BookingPrimaryButton(
            theme: stepTheme,
            label: '下一步',
            onPressed: hint == null ? () => _goToStep(2) : null,
          ),
        ],
      );
    }

    if (_currentStep == 2) {
      final serviceTheme = BookingArrivalLayout.themeFor(
        BookingPageAppearance.fromShop(shop).style,
        appearance: BookingPageAppearance.fromShop(shop),
        originalTheme: BookingPageAppearance.frontendThemeFromShop(
          shop,
          fallback: widget.theme,
        ),
      );
      final String? hint = _step2Hint;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '已選 $_selectedAddonCount 項加值服務',
                  style: TextStyle(
                    fontSize: 12,
                    color: serviceTheme.textColor.withValues(alpha: 0.7),
                  ),
                ),
              ),
              Text(
                '預估總額 ${ShopReportFormat.money(_estimatedTotal(shop))}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: serviceTheme.textColor,
                ),
              ),
            ],
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                hint,
                style: TextStyle(
                  fontSize: 12,
                  color: serviceTheme.textColor.withValues(alpha: 0.7),
                ),
              ),
            ),
          const SizedBox(height: 8),
          BookingPrimaryButton(
            theme: serviceTheme,
            label: '下一步',
            onPressed: hint == null ? () => _goToStep(3) : null,
          ),
        ],
      );
    }

    return BookingNextStepSection(
      shopName: shop['name']?.toString() ?? '',
      selectedPetIds: _selectedPetIds,
      startDate: _startDate,
      endDate: _endDate,
      canShow: _canShowFormFields,
      canSubmit: _canSubmit(serviceTypes),
      isBlacklisted: _isBlacklisted,
      selectedRoomType: _selectedRoomType == null
          ? null
          : <String, dynamic>{
              ..._selectedRoomType!,
              'selectedPetCount': _selectedPetIds.length,
            },
      nights: _nights,
      totalPrice: _selectedRoomType == null ? 0 : _initialPaymentTotal(shop),
      advanceMedicationAmount: _advanceMedicationAmount(shop),
      originalTotal: _selectedRoomType == null
          ? 0
          : (_calculateDiscountInfo(shop)['originalTotal'] ?? 0).toInt(),
      discountAmount: _selectedRoomType == null
          ? 0
          : (_calculateDiscountInfo(shop)['discountAmount'] ?? 0).toInt(),
      discountCampaignName: _selectedRoomType == null
          ? ''
          : (_calculateDiscountInfo(shop)['discountCampaignName'] ?? '')
                .toString(),
      specialDateSurchargeAmount: _selectedRoomType == null
          ? 0
          : (_calculateDiscountInfo(shop)['specialDateSurchargeAmount'] ?? 0)
                .toInt(),
      valueServices: _selectedValueServices,
      formKey: _formKey,
      shopId: widget.shopId,
      serviceTypes: serviceTypes,
      selectedServiceType: _selectedServiceType,
      customerNameController: _customerNameController,
      customerPhoneController: _customerPhoneController,
      noteController: _noteController,
      isSubmitting: _submitting,
      theme: _suiteTheme(shop),
      compact: true,
      selectedPets: _pets
          .where(
            (Map<String, dynamic> pet) => _selectedPetIds.contains(
              (pet['petId'] ?? pet['id'] ?? '').toString(),
            ),
          )
          .toList(),
      onServiceChanged: (value) {
        _updateSplitState(() {
          _selectedServiceType = value;
        });
      },
      onSubmitWithData: (BookingFormSubmitData data) async {
        await _submitBooking(
          shop,
          address: data.fullAddress,
          emergencyName: data.emergencyName,
          emergencyPhone: data.emergencyPhone,
          relation: data.emergencyRelation,
          emergencyAddress: data.emergencyAddress,
          phone2: data.secondaryPhone,
          depositAmount: data.calculatedDeposit,
          paymentMethod: data.paymentMethod,
          payAmountType: data.payAmountType,
          termsConsent: data.termsConsent,
          customFormAnswers: data.customFormAnswers,
          petFormAnswersByPetId: data.petFormAnswersByPetId,
          medicationRequest: _medicationRequest.isEmpty
              ? {}
              : {
                  ..._medicationRequest,
                  'expectedAdvanceAmount': _advanceMedicationAmount(shop),
                },
        );
      },
    );
  }
}
