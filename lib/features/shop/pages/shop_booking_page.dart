import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import '../../../core/models/customer_schedule_cutoff.dart';
import '../widgets/booking/booking_cream_header.dart';
import '../widgets/booking/booking_editorial_design.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_background_surface.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_arrival_layout.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_inline_calendar.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_appearance_scope.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/core/services/inspection_owner_context.dart';
import 'package:petnest_saas/core/services/stay_booking_readiness.dart';
// 檔案名稱：lib/features/shop/pages/shop_booking_page.dart
// 功能說明：前台住宿預約主頁，負責日期、寵物、房型、加值服務、優惠與送單流程。

import 'dart:async';
import 'dart:convert';

import 'package:petnest_saas/core/models/create_payment_request_model.dart';
import 'package:petnest_saas/core/services/payment_function_service.dart';
import 'package:petnest_saas/features/payment/pages/ecpay_payment_page.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/widgets/shop_point_rules_link.dart';
import 'package:petnest_saas/core/models/terms_consent_snapshot.dart';
import 'package:petnest_saas/core/models/custom_form_answer_model.dart';
import 'package:petnest_saas/core/services/shop_report_format.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petnest_saas/features/booking/pages/booking_success_page.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
import 'package:petnest_saas/features/booking/widgets/customer_active_campaigns_section.dart';
import 'package:petnest_saas/features/shop/pages/shop_announcement_page.dart';
import 'package:petnest_saas/core/widgets/app_drawer.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_app_drawer.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_room_type_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addon_section.dart';
import 'package:petnest_saas/core/models/daily_care_entitlement.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/services/daily_care_entitlement_math.dart';
import 'package:petnest_saas/core/services/daily_care_setting_service.dart';
import 'package:petnest_saas/features/shop/widgets/booking/daily_care_upgrade_card.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_pet_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_summary_helper.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_date_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_next_step_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_step_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/booking/front_calendar_payload.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addons_helper.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_calendar_dialog.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_campaign_ui.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_member_coupon_ui.dart';
import 'package:petnest_saas/core/models/point_setting_model.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_points_redeem_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/front_calendar_helper.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_submit_helper.dart';
import 'package:petnest_saas/core/models/discount_campaign_model.dart';
import 'package:petnest_saas/core/services/discount_campaign_service.dart';
import 'package:petnest_saas/core/services/discount_campaign_calculator.dart';
import 'package:petnest_saas/core/models/special_date_surcharge_model.dart';
import 'package:petnest_saas/core/services/special_date_surcharge_service.dart';
import 'package:petnest_saas/core/services/special_date_surcharge_calculator.dart';
import 'package:petnest_saas/core/models/member_coupon_model.dart';
import 'package:petnest_saas/core/services/member_coupon_service.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/coupon_template_model.dart';
import 'package:petnest_saas/features/booking/models/booking_form_submit_data.dart';
import '../../../core/models/payment_gateway_status.dart';
import 'package:petnest_saas/core/services/booking_service.dart';
import 'package:petnest_saas/core/services/stay_booking_function_service.dart';

// Feature sections retain the original library and private state.
part 'shop_booking_page_helpers_data.dart';
part 'shop_booking_page_helpers_pricing.dart';
part 'shop_booking_page_helpers_steps.dart';
part 'shop_booking_page_helpers_workspace.dart';
part 'shop_booking_page_helpers_coupons.dart';
part 'shop_booking_page_helpers_calendar.dart';
part 'shop_booking_page_helpers_submission.dart';
part 'shop_booking_page_helpers_feedback.dart';
part 'shop_booking_page_helpers_discounts.dart';
part 'shop_booking_page_helpers_summary.dart';

class ShopBookingPage extends StatefulWidget {
  const ShopBookingPage({
    super.key,
    required this.shopId,
    this.preSelectedRoomType,
    this.theme = HomeThemeModel.classicDefault,
    this.useModernDrawer = false,
  });

  final String shopId;
  final Map<String, dynamic>? preSelectedRoomType;
  final HomeThemeModel theme;
  final bool useModernDrawer;

  @override
  State<ShopBookingPage> createState() => _ShopBookingPageState();
}

class _ShopBookingPageState extends State<ShopBookingPage> {
  void _updateSplitState(VoidCallback update) => setState(update);

  late final Stream<Map<String, dynamic>?> _shopStream;
  List<DiscountCampaignModel> _enabledCampaigns =
      const <DiscountCampaignModel>[];
  bool _campaignsLoading = true;
  bool _campaignsError = false;
  StreamSubscription<List<DiscountCampaignModel>>? _campaignsSub;
  List<SpecialDateSurchargeModel> _enabledSpecialDateSurcharges =
      const <SpecialDateSurchargeModel>[];
  bool _specialDateSurchargesLoading = true;
  Map<String, int> _memberCampaignUsage = <String, int>{};
  Map<String, int> _memberCampaignUsedNights = <String, int>{};

  /// 👤 會員加入目前店家的時間
  /// 來源：shops/{shopId}/members/{uid}.createdAt
  DateTime? _memberJoinedAt;

  bool _isFirstBooking = false;
  bool _firstBookingLoading = true;
  List<MemberCouponModel> _availableMemberCoupons = const <MemberCouponModel>[];
  MemberCouponModel? _selectedMemberCoupon;
  bool _memberCouponsLoading = true;
  int _requestedPoints = 0;
  int _pointDiscountNtd = 0;
  Map<String, dynamic>? _currentShopData;

  final ScrollController _scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    _stayReadiness = StayBookingReadiness.watch(widget.shopId);

    _shopStream = ShopService.instance.streamShop(widget.shopId);

    _loadMemberData();
    _loadAddons();
    _listenPublicCampaigns();
    _loadSpecialDateSurcharges();
    _loadFirstBookingStatus();
    _loadMemberCampaignUsage();
    _loadAvailableMemberCoupons();
  }

  final _formKey = GlobalKey<FormState>();

  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _noteController = TextEditingController();

  bool _submitting = false;

  /// 🔒 同一次送出流程固定使用同一個請求 ID
  String? _bookingRequestId;

  /// 🔒 記錄產生 requestId 時的預約內容
  String? _bookingRequestSignature;

  final bool _checkingRange = false;
  bool _isBlacklisted = false;

  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _tempStartDate;
  DateTime? _tempEndDate;
  String? _selectedServiceType;
  Map<String, dynamic>? _selectedRoomType;
  bool _showAddons = true;
  final List<Map<String, dynamic>> _selectedValueServices = [];
  final Map<String, List<String>> _selectedCustomServices = {};

  /// 🕐 每日分時段服務選擇結果
  ///
  /// 第一層 key：服務 ID
  /// 第二層 key：寵物 ID
  /// 第三層 key：住宿日期 yyyy-MM-dd
  /// value：該日期選擇的時段 ID 清單
  final Map<String, Map<String, Map<String, List<String>>>>
  _selectedDailyTimedServices = {};
  Map<String, dynamic>? _selectedTimeAddon, _selectedDepartureAddon;
  Map<String, dynamic>? _addonData;
  bool _addonLoading = true;
  DailyCareSettingModel _dailyCareSetting = const DailyCareSettingModel();
  String? _selectedDailyCareAddonId;

  bool _rangeChecked = false;
  bool _rangeBookable = false;
  String _rangeMessage = '';

  /// 1 日期與貓咪、2 房型與服務、3 費用與確認
  int _currentStep = 1;

  final List<String> _selectedPetIds = [];
  final _medicationFormKey = GlobalKey<FormState>();
  Map<String, dynamic> _medicationDraft = {};

  List<Map<String, dynamic>> _pets = [];

  DateTime _calendarMonth = DateTime.now();
  Future<FrontCalendarPayload>? _calendarFuture;

  @override
  void dispose() {
    _campaignsSub?.cancel();
    _scrollController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // Keep one subscription while draft fields and booking steps rebuild.
  late final Stream<StayBookingReadiness> _stayReadiness;

  @override
  Widget build(BuildContext context) => StreamBuilder<StayBookingReadiness>(
    stream: _stayReadiness,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('住宿預約')),
          body: const Center(child: Text('住宿房間資料讀取失敗，請稍後再試')),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return _buildWithReadiness(context, snapshot.data!.ready);
    },
  );
}
