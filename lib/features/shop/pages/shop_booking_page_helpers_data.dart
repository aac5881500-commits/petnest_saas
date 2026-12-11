part of 'shop_booking_page.dart';

extension _ShopBookingPageData on _ShopBookingPageState {
  Map<String, dynamic> get _medicationRequest {
    final preferences = medList(
      _medicationDraft['preferences'],
    ).where((entry) => _selectedPetIds.contains(entry['petId'])).toList();
    return preferences.isEmpty ? {} : {'preferences': preferences};
  }

  void _resetMedicationIfDatesChanged(DateTime? start, DateTime? end) {
    if ((_startDate == start && _endDate == end) || _medicationDraft.isEmpty) {
      return;
    }
    final hadRequest = _medicationRequest.isNotEmpty;
    _medicationDraft = {};
    if (hadRequest) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('住宿日期已變更，請重新確認用藥安排。')));
    }
  }

  Future<void> _loadMemberData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('user_profiles')
        .doc(InspectionOwnerContext.readUid(user.uid))
        .get();

    final data = doc.data();
    if (data == null) return;

    final shopMemberDoc = await FirebaseFirestore.instance
        .collection('shops')
        .doc(widget.shopId)
        .collection('members')
        .doc(InspectionOwnerContext.readUid(user.uid))
        .get();

    final shopMemberData = shopMemberDoc.data() ?? {};
    final isShopBlacklisted = shopMemberData['blacklisted'] == true;

    /// 👤 會員加入目前店家的時間
    final dynamic memberCreatedAt = shopMemberData['createdAt'];

    DateTime? memberJoinedAt;

    if (memberCreatedAt is Timestamp) {
      memberJoinedAt = memberCreatedAt.toDate();
    }

    if (!mounted) return;

    _updateSplitState(() {
      _customerNameController.text = data['name'] ?? '';
      _customerPhoneController.text = data['phone'] ?? '';
      _isBlacklisted = isShopBlacklisted;
      _memberJoinedAt = memberJoinedAt;
    });
  }

  Future<void> _loadAddons() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .collection('addons')
          .doc('main')
          .get();
      if (!mounted) {
        return;
      }
      _updateSplitState(() {
        _addonData = doc.data();
        _addonLoading = false;
      });
    } catch (error) {
      debugPrint('讀取住宿加購失敗：$error');
      if (mounted) {
        _updateSplitState(() {
          _addonLoading = false;
        });
      }
    }
    try {
      final DailyCareSettingModel setting = await DailyCareSettingService
          .instance
          .getSetting(widget.shopId);
      if (!mounted) {
        return;
      }
      _updateSplitState(() {
        _dailyCareSetting = setting;
      });
    } catch (error) {
      debugPrint('讀取每日照護設定失敗：$error');
    }
  }

  void _listenPublicCampaigns() {
    _campaignsSub?.cancel();
    _campaignsSub = DiscountCampaignService.instance
        .streamPublicCampaigns(widget.shopId)
        .listen(
          (List<DiscountCampaignModel> campaigns) {
            if (!mounted) {
              return;
            }
            _updateSplitState(() {
              _enabledCampaigns = campaigns;
              _campaignsLoading = false;
              _campaignsError = false;
            });
          },
          onError: (_) {
            if (!mounted) {
              return;
            }
            _updateSplitState(() {
              _campaignsLoading = false;
              _campaignsError = true;
            });
          },
        );
  }

  Future<void> _loadSpecialDateSurcharges() async {
    try {
      final List<SpecialDateSurchargeModel> surcharges =
          await SpecialDateSurchargeService.instance.getEnabledSurcharges(
            widget.shopId,
          );

      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _enabledSpecialDateSurcharges = surcharges;
        _specialDateSurchargesLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _enabledSpecialDateSurcharges = const <SpecialDateSurchargeModel>[];
        _specialDateSurchargesLoading = false;
      });

      debugPrint('讀取特殊日期加價失敗：$error');
    }
  }

  Future<void> _loadFirstBookingStatus() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _isFirstBooking = false;
        _firstBookingLoading = false;
      });
      return;
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('bookings')
              .where('shopId', isEqualTo: widget.shopId)
              .where(
                'userId',
                isEqualTo: InspectionOwnerContext.readUid(user.uid),
              )
              .get();

      final bool hasValidBooking = snapshot.docs.any((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        final String status = (document.data()['status'] ?? '').toString();

        return status == 'pending' ||
            status == 'confirmed' ||
            status == 'checked_in' ||
            status == 'completed';
      });

      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _isFirstBooking = !hasValidBooking;
        _firstBookingLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      // 查詢失敗時不套用首次優惠，避免誤折。
      _updateSplitState(() {
        _isFirstBooking = false;
        _firstBookingLoading = false;
      });

      debugPrint('判斷首次預約失敗：$error');
    }
  }

  Future<void> _loadMemberCampaignUsage() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _memberCampaignUsage = <String, int>{};
        _memberCampaignUsedNights = <String, int>{};
      });
      return;
    }

    try {
      final List<Map<String, int>> results =
          await Future.wait(<Future<Map<String, int>>>[
            DiscountCampaignService.instance.getMemberCampaignUsage(
              shopId: widget.shopId,
              userId: InspectionOwnerContext.readUid(user.uid),
            ),
            DiscountCampaignService.instance.getMemberCampaignUsedNights(
              shopId: widget.shopId,
              userId: InspectionOwnerContext.readUid(user.uid),
            ),
          ]);

      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _memberCampaignUsage = results[0];
        _memberCampaignUsedNights = results[1];
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _updateSplitState(() {
        _memberCampaignUsage = <String, int>{};
        _memberCampaignUsedNights = <String, int>{};
      });

      debugPrint('讀取會員優惠使用資料失敗：$error');
    }
  }

  Future<void> _loadAvailableMemberCoupons() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      _updateSplitState(() {
        _availableMemberCoupons = const <MemberCouponModel>[];
        _selectedMemberCoupon = null;
        _memberCouponsLoading = false;
      });
      return;
    }

    try {
      final List<MemberCouponModel> coupons = await MemberCouponService.instance
          .getAvailableMemberCoupons(
            shopId: widget.shopId,
            userId: InspectionOwnerContext.readUid(user.uid),
          );

      if (!mounted) return;

      _updateSplitState(() {
        _availableMemberCoupons = coupons;
        _memberCouponsLoading = false;

        if (_selectedMemberCoupon != null &&
            !coupons.any(
              (MemberCouponModel coupon) =>
                  coupon.id == _selectedMemberCoupon!.id,
            )) {
          _selectedMemberCoupon = null;
        }
      });
    } catch (error) {
      debugPrint('讀取會員優惠券失敗：$error');

      if (!mounted) return;

      _updateSplitState(() {
        _availableMemberCoupons = const <MemberCouponModel>[];
        _selectedMemberCoupon = null;
        _memberCouponsLoading = false;
      });
    }
  }
}
