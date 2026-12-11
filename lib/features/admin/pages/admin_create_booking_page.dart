import '../widgets/admin_manual_campaign_list.dart';
// 檔案名稱：lib/features/admin/pages/admin_create_booking_page.dart
// 功能說明：店家可搜尋會員，後續會接快速建立會員、建立寵物與建立訂單
// 🧾 後台手動新增訂單頁

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:petnest_saas/core/services/shop_service.dart';
import 'package:petnest_saas/features/shop/widgets/booking/front_calendar_helper.dart';
import 'package:petnest_saas/features/shop/widgets/booking/front_calendar_payload.dart';
import 'package:petnest_saas/core/services/booking_service.dart';
import 'package:petnest_saas/features/admin/widgets/admin_quick_create_pet_dialog.dart';
import 'package:petnest_saas/features/admin/widgets/admin_quick_create_member_dialog.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addon_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addons_helper.dart';
import 'package:petnest_saas/features/admin/widgets/admin_create_booking_confirm_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_member_search_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_selected_member_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_pet_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_date_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_room_type_section.dart';
import 'package:petnest_saas/core/models/policy_applicable_service.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/services/shop_member_kind.dart';
import 'package:petnest_saas/core/services/shop_plan_service.dart';
import 'package:petnest_saas/core/services/shop_permission_service.dart';
import 'package:petnest_saas/core/models/discount_campaign_model.dart';
import 'package:petnest_saas/core/services/discount_campaign_service.dart';
import 'package:petnest_saas/core/services/discount_campaign_calculator.dart';
import 'package:petnest_saas/core/models/special_date_surcharge_model.dart';
import 'package:petnest_saas/core/services/special_date_surcharge_service.dart';
import 'package:petnest_saas/core/services/special_date_surcharge_calculator.dart';
import 'package:petnest_saas/core/navigation/admin_booking_route.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
import 'package:petnest_saas/core/services/stay_booking_function_service.dart';
import 'package:petnest_saas/core/services/shop_policy_service.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/services/home_banner_service.dart';
import 'package:petnest_saas/features/admin/widgets/admin_create_flow_scaffold.dart';
import 'package:petnest_saas/features/admin/widgets/admin_create_custom_form_section.dart';
import 'package:petnest_saas/core/models/booking_order_form_answers.dart';
import 'package:petnest_saas/core/models/custom_form_answer_model.dart';
import 'package:petnest_saas/core/models/custom_form_model.dart';
import 'package:petnest_saas/core/models/custom_form_pet_condition.dart';
import 'package:petnest_saas/core/services/custom_form_service.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_step_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/booking/policy_sign_method_field.dart';
import 'package:petnest_saas/core/models/daily_care_entitlement.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/services/daily_care_entitlement_math.dart';
import 'package:petnest_saas/core/services/daily_care_photo_function_service.dart';
import 'package:petnest_saas/core/services/daily_care_setting_service.dart';
import 'package:petnest_saas/features/shop/widgets/booking/daily_care_upgrade_card.dart';
import 'package:petnest_saas/core/models/point_setting_model.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_points_redeem_section.dart';

class AdminCreateBookingPage extends StatefulWidget {
  const AdminCreateBookingPage({super.key, required this.shopId});

  final String shopId;

  @override
  State<AdminCreateBookingPage> createState() => _AdminCreateBookingPageState();
}

class _AdminCreateBookingPageState extends State<AdminCreateBookingPage> {
  int _memberSelectionVersion = 0;
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _keyword = '';
  Map<String, dynamic>? _selectedMember;
  int _step = 0;
  final _medicationFormKey = GlobalKey<FormState>();
  Map<String, dynamic> _medicationDraft = {};

  List<Map<String, dynamic>> get _medicationPreferences => medList(
    _medicationDraft['preferences'],
  ).where((entry) => _selectedPetIds.contains(entry['petId'])).toList();

  int? _medicationEstimate(Map<String, dynamic> setting) {
    final start = _startDate;
    final end = _endDate;
    if (start == null || end == null) return null;
    return medicationPreferenceAmount(
      setting,
      _medicationPreferences,
      end.difference(start).inDays,
    );
  }

  int _advanceMedicationAmount(Map<String, dynamic> setting) =>
      medicationCollectsAdvance(setting)
      ? _medicationEstimate(setting) ?? 0
      : 0;

  late final String _bookingRequestId = FirebaseFirestore.instance
      .collection('bookings')
      .doc()
      .id;
  final Set<String> _selectedPetIds = <String>{};
  DateTime? _startDate;
  DateTime? _endDate;

  String _adminOrderSource = '電話預約';
  CustomFormModel? _adminForm;
  Map<String, dynamic> _adminFormAnswers = <String, dynamic>{};
  Map<String, Map<String, dynamic>> _adminPetFormAnswers =
      <String, Map<String, dynamic>>{};
  final Map<String, GlobalKey> _adminFormKeys = <String, GlobalKey>{};
  Map<String, dynamic>? _selectedRoomType;
  bool _applyLongStayDiscount = true;

  /// ===============================
  /// 💰 手動訂單訂金與付款設定
  /// ===============================
  bool _depositEnabled = false;
  int _depositAmount = 0;
  double _depositRate = 0;
  String _depositBase = 'total';

  ShopPaymentCatalog _paymentCatalog = const ShopPaymentCatalog(
    methods: <ShopPaymentMethodOption>[],
    isDepositMode: false,
    serviceType: PolicyApplicableService.accommodation,
  );

  String? _paymentMethod;
  String _payAmountType = 'deposit';
  bool _submitting = false;
  int _requestedPoints = 0;
  int _pointDiscountNtd = 0;
  bool _policyRequired = false;
  int _policyVersion = 0;
  String? _policySignMethod;
  bool _policyError = false;
  final GlobalKey _policyKey = GlobalKey();
  final ScrollController _scrollController = ScrollController(
    keepScrollOffset: false,
  );
  bool _addonLoading = true;
  Map<String, dynamic>? _addonData;
  bool _campaignsLoading = true;
  bool _campaignsFailed = false;

  List<SpecialDateSurchargeModel> _enabledSpecialDateSurcharges =
      const <SpecialDateSurchargeModel>[];

  bool _specialDateSurchargesLoading = true;

  List<DiscountCampaignModel> _enabledCampaigns =
      const <DiscountCampaignModel>[];
  Map<String, int> _memberCampaignUsage = <String, int>{};
  Map<String, int> _memberCampaignUsedNights = <String, int>{};

  /// 👤 目前選擇會員加入本店的時間
  /// 來源：shops/{shopId}/members/{uid}.createdAt
  DateTime? _memberJoinedAt;

  bool _isFirstBooking = false;
  bool _firstBookingLoading = false;
  Map<String, dynamic>? _selectedTimeAddon;
  Map<String, dynamic>? _selectedDepartureAddon;
  DailyCareSettingModel _dailyCareSetting = const DailyCareSettingModel();
  String? _selectedDailyCareAddonId;
  final List<Map<String, dynamic>> _selectedValueServices = [];
  final Set<String> _selectedAddonNames = <String>{};
  final Map<String, List<String>> _selectedCustomServices = {};

  final Map<String, Map<String, Map<String, List<String>>>>
  _selectedDailyTimedServices = {};

  final List<Map<String, dynamic>> _pets = [];
  final List<Map<String, dynamic>> _tempPetCatalog = [];

  @override
  void initState() {
    super.initState();

    _loadAddons();
    _loadDiscountCampaigns();
    _loadSpecialDateSurcharges();
    _loadShopPaymentSettings();
    _loadPolicy();
    _loadAdminForm();
  }

  Future<void> _loadAdminForm() async {
    final CustomFormModel form = await CustomFormService.instance.getForm(
      shopId: widget.shopId,
      formType: CustomFormType.adminCreate,
    );
    if (!mounted) {
      return;
    }
    setState(() => _adminForm = form);
  }

  List<Map<String, dynamic>> get _selectedPets {
    return _pets
        .where(
          (Map<String, dynamic> pet) => _selectedPetIds.contains(
            (pet['petId'] ?? pet['id'] ?? '').toString(),
          ),
        )
        .toList();
  }

  CustomFormValidationResult _validateAdminForm() {
    final CustomFormModel? form = _adminForm;
    if (form == null || !form.shouldCollectAnswers) {
      return CustomFormValidationResult.ok;
    }
    final CustomFormValidationResult order =
        BookingOrderFormAnswers.validateOrder(
          form: form,
          answersByQuestionId: _adminFormAnswers,
        );
    if (!order.isValid) {
      return order;
    }
    for (final Map<String, dynamic> pet in _selectedPets) {
      final String petId = CustomFormPetCondition.petIdOf(pet);
      final CustomFormValidationResult petCheck =
          BookingOrderFormAnswers.validatePet(
            form: form,
            pet: pet,
            answersByQuestionId:
                _adminPetFormAnswers[petId] ?? const <String, dynamic>{},
          );
      if (!petCheck.isValid) {
        return petCheck;
      }
    }
    return CustomFormValidationResult.ok;
  }

  Future<void> _loadPolicy() async {
    final Map<String, dynamic>? policy = await ShopPolicyService.instance
        .getCheckinPolicy(widget.shopId);
    if (!mounted || policy == null) {
      return;
    }
    final Map<String, dynamic> filtered = ShopPolicyService.instance
        .filterPolicyForService(
          policy: policy,
          serviceType: PolicyApplicableService.accommodation,
        );
    setState(() {
      _policyRequired = ShopPolicyService.instance.policyRequiresSignature(
        filteredPolicy: filtered,
      );
      _policyVersion = ShopPolicyService.servicePolicyVersion(
        policy: policy,
        serviceType: PolicyApplicableService.accommodation,
      );
    });
  }

  void _goToStep(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.minScrollExtent);
    });
  }

  Future<void> _advanceStep() async {
    if (_submitting) {
      return;
    }
    if (_step == 0) {
      if (_selectedMember == null || _selectedPetIds.isEmpty) {
        return;
      }
      setState(() {
        _selectedRoomType = null;
      });
      _goToStep(1);
      return;
    }
    if (_step == 1) {
      if (_startDate == null || _endDate == null) {
        return;
      }
      _goToStep(2);
      return;
    }
    if (_step == 2) {
      if (_selectedRoomType == null) {
        return;
      }
      _goToStep(3);
      return;
    }
    if (_step == 3) {
      if (_medicationFormKey.currentState?.validate() == false) {
        final fieldContext = _medicationFormKey.currentContext;
        if (fieldContext != null) {
          await Scrollable.ensureVisible(fieldContext);
        }
        return;
      }
      _goToStep(4);
      return;
    }
    if (_step == 4) {
      if (_paymentMethod == null) {
        return;
      }
      if (_policyRequired &&
          !PolicySignMethods.isAllowed(
            _policySignMethod,
            allowMemberOnline: !ShopMemberKind.isManualMember(_selectedMember),
          )) {
        setState(() => _policyError = true);
        await _scrollToPolicy();
        return;
      }
      if (_adminForm?.shouldCollectAnswers == true) {
        final CustomFormValidationResult result = _validateAdminForm();
        if (!result.isValid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.message.isEmpty ? '請完成手動訂單表單必填題' : result.message,
              ),
            ),
          );
          return;
        }
      }
      _goToStep(5);
      return;
    }
    if (_step == 5) {
      await _submitBooking();
    }
  }

  Future<void> _scrollToPolicy() async {
    final BuildContext? target = _policyKey.currentContext;
    if (target == null) {
      return;
    }
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 280),
      alignment: 0.12,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _keywordController.dispose();
    _noteController.dispose();
    _scrollController.dispose();
    super.dispose();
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
      setState(() {
        _addonData = doc.data();
        _addonLoading = false;
      });
    } catch (error) {
      debugPrint('讀取住宿加購失敗：$error');
      if (mounted) {
        setState(() {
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
      setState(() {
        _dailyCareSetting = setting;
      });
    } catch (error) {
      debugPrint('讀取每日照護設定失敗：$error');
    }
  }

  DailyCareEntitlement? _dailyCareQuote() {
    try {
      return _dailyCareQuoteForSubmit();
    } catch (_) {
      return null;
    }
  }

  DailyCareEntitlement _dailyCareQuoteForSubmit() {
    return DailyCareEntitlementMath.resolve(
      setting: _dailyCareSetting,
      isDaycare: false,
      shopDaycareOn: true,
      offerId:
          (_selectedRoomType?['roomTypeId'] ?? _selectedRoomType?['id'] ?? '')
              .toString(),
      offerName: (_selectedRoomType?['name'] ?? '').toString(),
      purchaseAddon:
          _selectedDailyCareAddonId != null &&
          _selectedDailyCareAddonId!.isNotEmpty,
      nights: _startDate != null && _endDate != null
          ? _endDate!.difference(_startDate!).inDays
          : 1,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  /// 讀取店家訂金與付款方式設定。
  Future<void> _loadShopPaymentSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get();

      final data = doc.data();

      if (data == null || !mounted) {
        return;
      }

      final depositType = (data['depositType'] ?? 'fixed').toString();
      final rawDepositValue = data['depositValue'] ?? 0;

      final depositValue = rawDepositValue is num
          ? rawDepositValue.toInt()
          : int.tryParse(rawDepositValue.toString()) ?? 0;

      final ShopPaymentCatalog catalog = ShopPaymentMethods.resolve(
        shopData: data,
        serviceType: PolicyApplicableService.accommodation,
      );

      setState(() {
        _depositEnabled = data['depositEnabled'] == true;
        _depositBase = (data['depositBase'] ?? 'room').toString();

        if (depositType == 'percent') {
          _depositAmount = 0;
          _depositRate = depositValue / 100;
        } else {
          _depositAmount = depositValue;
          _depositRate = 0;
        }

        _paymentCatalog = catalog;
        _paymentMethod = ShopPaymentMethods.coerceAdminCreateMethod(
          catalog: catalog,
          selected: _paymentMethod,
        );

        if (!_depositEnabled) {
          _payAmountType = 'full';
        }
      });
    } catch (error) {
      debugPrint('手動訂單讀取付款設定失敗：$error');
    }
  }

  Future<void> _loadDiscountCampaigns() async {
    if (mounted) {
      setState(() {
        _campaignsLoading = true;
        _campaignsFailed = false;
      });
    }
    try {
      final List<DiscountCampaignModel> campaigns =
          await DiscountCampaignService.instance.getEnabledCampaigns(
            widget.shopId,
          );

      if (!mounted) {
        return;
      }

      setState(() {
        _enabledCampaigns = campaigns;
        _campaignsLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _enabledCampaigns = const <DiscountCampaignModel>[];
        _campaignsLoading = false;
        _campaignsFailed = true;
      });

      debugPrint('手動訂單讀取優惠失敗：$error');
    }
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

      setState(() {
        _enabledSpecialDateSurcharges = surcharges;
        _specialDateSurchargesLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _enabledSpecialDateSurcharges = const <SpecialDateSurchargeModel>[];
        _specialDateSurchargesLoading = false;
      });

      debugPrint('後台讀取特殊日期加價失敗：$error');
    }
  }

  String get _stayHint {
    if (_step == 0) {
      if (_selectedMember == null) {
        return '請搜尋或快速建立會員';
      }
      if (_selectedPetIds.isEmpty) {
        return '請至少選擇一隻寵物';
      }
      return '';
    }
    if (_step == 1) {
      if (_startDate == null || _endDate == null) {
        return '請先選擇入住與退房日期';
      }
      return '';
    }
    if (_step == 2) {
      if (_selectedRoomType == null) {
        return '請選擇房型';
      }
      return '';
    }
    if (_step == 4) {
      if (_paymentMethod == null ||
          !ShopPaymentMethods.isAdminCreateSelectable(_paymentMethod!)) {
        return '請選擇付款方式';
      }
      return '';
    }
    return '';
  }

  bool get _policyMissing =>
      _policyRequired &&
      !PolicySignMethods.isAllowed(
        _policySignMethod,
        allowMemberOnline: !ShopMemberKind.isManualMember(_selectedMember),
      );

  bool get _stayCanAdvance => _stayHint.isEmpty && !_submitting;

  @override
  Widget build(BuildContext context) {
    const List<String> titles = <String>[
      '會員與寵物',
      '日期',
      '房型',
      '加值服務',
      '費用與條款',
      '確認建立',
    ];
    return StreamBuilder<Map<String, dynamic>?>(
      stream: ShopService.instance.streamShop(widget.shopId),
      builder: (BuildContext context, AsyncSnapshot<Map<String, dynamic>?> snap) {
        final HomeThemeModel theme = HomeBannerService.instance.themeFromShop(
          snap.data,
        );
        final int nights = _startDate != null && _endDate != null
            ? _endDate!.difference(_startDate!).inDays
            : 0;
        final Map<String, dynamic>? discountInfo =
            _selectedRoomType != null && nights > 0
            ? _calculateAdminDiscountInfo(
                roomType: _selectedRoomType!,
                nights: nights,
              )
            : null;
        final medicationSetting = medMap(snap.data?['medicationSetting']);
        final advanceMedication = _advanceMedicationAmount(medicationSetting);
        final String totalText = discountInfo == null
            ? ''
            : 'NT\$${PointSettingModel.payableAfterPoints(afterCoupon: (discountInfo['finalTotal'] as num?)?.toInt() ?? 0, pointAmount: _pointDiscountNtd) + advanceMedication}';
        return AdminCreateFlowScaffold(
          title: '手動新增住宿訂單',
          theme: theme,
          stepIndex: _step,
          stepTitles: titles,
          primaryLabel: _step == 5
              ? '建立訂單'
              : _step == 1
              ? '選擇房型'
              : _step == 2
              ? '選擇加值服務'
              : _step == 3
              ? '確認費用'
              : '下一步',
          primaryEnabled: _stayCanAdvance,
          hint: _stayHint,
          actionHint: (_step == 4 && _policyMissing) ? '請先選擇住宿條款確認方式' : '',
          onActionHint: (_step == 4 && _policyMissing) ? _scrollToPolicy : null,
          busy: _submitting,
          onBack: _backWithinOrder,
          onBackStep: _step == 0 ? null : () => setState(() => _step -= 1),
          onPrimary: _advanceStep,
          summary: AdminCreateFeeSummaryCard(
            theme: theme,
            lines: <String>[
              if (_selectedMember != null)
                '會員：${(_selectedMember!['name'] ?? '').toString()}',
              if (_selectedPetIds.isNotEmpty) '寵物：${_selectedPetIds.length} 隻',
              if (_startDate != null && _endDate != null) '住宿：$nights 晚',
              if (_selectedRoomType != null)
                '房型：${(_selectedRoomType!['name'] ?? '').toString()}',
              if (discountInfo != null) ...[
                '費用小計：NT\$ ${discountInfo['originalTotal']}',
                if (((discountInfo['discountAmount'] ?? 0) as num) > 0)
                  '自動優惠：- NT\$ ${discountInfo['discountAmount']}（${discountInfo['discountBase'] == 'total' ? '含加值服務，不含用藥' : '依活動適用範圍'}）',
                if (_pointDiscountNtd > 0) '點數折抵：- NT\$ $_pointDiscountNtd',
                if (advanceMedication > 0) '用藥另加：NT\$ $advanceMedication',
              ],
            ],
            benefitText: ((discountInfo?['discountAmount'] ?? 0) as num) > 0
                ? '已優惠 NT\$ ${discountInfo!['discountAmount']}'
                : '',
            totalLabel: '預估總額',
            totalAmount: totalText,
          ),
          body: ListView(
            key: ValueKey('manual-stay-step-$_step'),
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(16, 8, 16, _step == 4 ? 140 : 24),
            children: <Widget>[
              if (_step > 0 && _selectedMember != null) ...<Widget>[
                _selectedMemberCard(theme: theme),
                const SizedBox(height: 12),
              ],
              if (_step == 0) ...<Widget>[
                if (_selectedMember == null) ...<Widget>[
                  BookingThemedCard(
                    theme: theme,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '會員與寵物',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.textColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '搜尋既有會員，或建立無 APP 客人資料。',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textColor.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _keywordController,
                          inputFormatters: [
                            TextInputFormatter.withFunction((
                              oldValue,
                              newValue,
                            ) {
                              final text = newValue.text;
                              return RegExp(r'^\d+$').hasMatch(text) &&
                                      text.length > 10
                                  ? oldValue
                                  : newValue;
                            }),
                          ],
                          decoration: InputDecoration(
                            hintText: '搜尋姓名或電話',
                            prefixIcon: Icon(
                              Icons.search,
                              color: theme.primaryColor,
                            ),
                            filled: true,
                            fillColor: theme.cardColor,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: theme.cardBorderColor,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: theme.primaryColor,
                                width: 1.5,
                              ),
                            ),
                            suffixIcon: _keyword.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      setState(() {
                                        _keywordController.clear();
                                        _keyword = '';
                                        _selectedMember = null;
                                        _selectedPetIds.clear();
                                        _step = 0;
                                      });
                                    },
                                  ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onChanged: (String value) {
                            setState(() => _keyword = value.trim());
                          },
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _quickCreateMember,
                            icon: const Icon(Icons.person_add_alt_1),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.primaryColor,
                              side: BorderSide(
                                color: theme.primaryColor.withValues(alpha: .4),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            label: const Text('建立無 APP 客人資料'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _memberSearchResult(theme),
                ] else ...<Widget>[
                  _selectedMemberCard(theme: theme, allowChange: true),
                ],
                if (_selectedMember != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _petSection(theme),
                ],
              ],
              if (_step >= 2 && _step <= 3)
                AdminManualCampaignList(
                  campaigns: _enabledCampaigns,
                  discountInfo: discountInfo,
                  loading: _campaignsLoading,
                  failed: _campaignsFailed,
                  onRetry: _loadDiscountCampaigns,
                  activeId: (discountInfo?['discountCampaignId'] ?? '')
                      .toString(),
                  theme: theme,
                ),
              if (_step == 1) _dateSection(),
              if (_step == 2) ...<Widget>[_roomTypeSection()],
              if (_step == 3) ...<Widget>[
                _addonSection(theme),
                if (medicationSetting['enabled'] == true &&
                    _startDate != null &&
                    _endDate != null &&
                    _selectedPets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Form(
                    key: _medicationFormKey,
                    child: BookingMedicationRequestSection(
                      theme: theme,
                      pets: _selectedPets,
                      setting: medicationSetting,
                      startDate: _startDate!,
                      endDate: _endDate!,
                      initial: _medicationDraft,
                      onChanged: (draft) =>
                          setState(() => _medicationDraft = draft),
                    ),
                  ),
                ],
                if (_selectedRoomType != null)
                  DailyCareUpgradeCard(
                    setting: _dailyCareSetting,
                    isDaycare: false,
                    shopDaycareOn: true,
                    offerId:
                        (_selectedRoomType!['roomTypeId'] ??
                                _selectedRoomType!['id'] ??
                                '')
                            .toString(),
                    offerName: (_selectedRoomType!['name'] ?? '').toString(),
                    nights: _startDate != null && _endDate != null
                        ? _endDate!.difference(_startDate!).inDays
                        : 1,
                    startDate: _startDate,
                    endDate: _endDate,
                    selectedPlanId: _selectedDailyCareAddonId,
                    onChanged: (String? id) {
                      setState(() {
                        _selectedDailyCareAddonId = id;
                      });
                    },
                  ),
              ],
              if (_step == 4) ...<Widget>[
                _confirmSection(),
                const SizedBox(height: 12),
                AdminCreateCustomFormSection(
                  form: _adminForm,
                  answers: _adminFormAnswers,
                  theme: theme,
                  fieldKeys: _adminFormKeys,
                  pets: _selectedPets,
                  petAnswersByPetId: _adminPetFormAnswers,
                  onChanged: (Map<String, dynamic> next) {
                    setState(() => _adminFormAnswers = next);
                  },
                  onPetChanged: (String petId, Map<String, dynamic> next) {
                    setState(() {
                      _adminPetFormAnswers = <String, Map<String, dynamic>>{
                        ..._adminPetFormAnswers,
                        petId: next,
                      };
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (_policyRequired)
                  KeyedSubtree(
                    key: _policyKey,
                    child: PolicySignMethodField(
                      allowMemberOnline: !ShopMemberKind.isManualMember(
                        _selectedMember,
                      ),
                      value: _policySignMethod,
                      title: '住宿條款簽署方式',
                      serviceLabel: '住宿條款',
                      showError: _policyError,
                      theme: theme,
                      onChanged: (String value) {
                        setState(() {
                          _policySignMethod = value;
                          _policyError = false;
                        });
                      },
                    ),
                  ),
                if (_policyRequired) const SizedBox(height: 72),
              ],
              if (_step == 5) _confirmSection(reviewOnly: true),
            ],
          ),
        );
      },
    );
  }

  Widget _selectedMemberCard({
    HomeThemeModel? theme,
    bool allowChange = false,
  }) {
    final member = _selectedMember;

    if (member == null) {
      return const SizedBox();
    }

    return AdminSelectedMemberCard(
      member: member,
      shopId: widget.shopId,
      theme: theme,
      onChangeMember: allowChange ? _changeMember : null,
    );
  }

  void _changeMember() {
    setState(() {
      _memberSelectionVersion++;
      _selectedMember = null;
      _selectedPetIds.clear();
      _pets.clear();
      _tempPetCatalog.clear();
      _keywordController.clear();
      _keyword = '';
      _requestedPoints = 0;
      _pointDiscountNtd = 0;
      _medicationDraft = {};
      _adminFormAnswers = {};
      _adminPetFormAnswers = {};
      _memberCampaignUsage = {};
      _memberCampaignUsedNights = {};
      _memberJoinedAt = null;
      _isFirstBooking = false;
      _firstBookingLoading = false;
    });
  }

  void _backWithinOrder() {
    if (_step > 0) {
      setState(() => _step -= 1);
    } else if (_selectedMember != null) {
      _changeMember();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _quickCreateMember() async {
    final shopDoc = await FirebaseFirestore.instance
        .collection('shops')
        .doc(widget.shopId)
        .get();

    final shop = shopDoc.data() ?? <String, dynamic>{};

    if (!ShopPermissionService.canCreateMember(shop)) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ShopPermissionService.restrictedMessage())),
      );

      return;
    }
    if (!mounted) return;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AdminQuickCreateMemberDialog(
        defaultPhone: _keyword,
        theme: HomeBannerService.instance.themeFromShop(shop),
      ),
    );

    if (result == null) return;

    final phone = result['phone'] ?? '';

    final exists = await FirebaseFirestore.instance
        .collection('shops')
        .doc(widget.shopId)
        .collection('members')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();

    if (exists.docs.isNotEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('此手機號碼已存在會員')));

      return;
    }

    if (!mounted) return;

    final DateTime joinedAt = DateTime.now();

    setState(() {
      _tempPetCatalog.clear();
      _pets.clear();
      _selectedPetIds.clear();
      _selectedMember = {
        'userId': FirebaseFirestore.instance
            .collection('user_profiles')
            .doc()
            .id,
        'isTempAdminMember': true,
        'source': ShopMemberKind.adminSource,
        'name': result['name'],
        'phone': result['phone'],
        'email': '',
        'address': result['address'],
        'emergencyContact': {
          'name': result['emergencyName'],
          'phone': result['emergencyPhone'],
          'relation': result['emergencyRelation'],
          'address': result['emergencyAddress'],
        },
      };

      _keywordController.text = result['phone'] ?? '';
      _keyword = result['phone'] ?? '';

      /// 👤 快速建立會員視為現在加入本店
      _memberJoinedAt = joinedAt;

      _memberCampaignUsage = <String, int>{};
      _memberCampaignUsedNights = <String, int>{};
      _isFirstBooking = true;
      _firstBookingLoading = false;
      _paymentMethod = ShopPaymentMethods.coerceAdminCreateMethod(
        catalog: _paymentCatalog,
        selected: _paymentMethod,
      );
    });

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已暫存會員，送出訂單後才會正式建立')));
  }

  Future<void> _loadMemberCampaignUsage(String userId) async {
    if (userId.isEmpty) {
      if (!mounted || _selectedMember?['userId'] != userId) return;

      setState(() {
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
              userId: userId,
            ),
            DiscountCampaignService.instance.getMemberCampaignUsedNights(
              shopId: widget.shopId,
              userId: userId,
            ),
          ]);

      if (!mounted || _selectedMember?['userId'] != userId) return;

      setState(() {
        _memberCampaignUsage = results[0];
        _memberCampaignUsedNights = results[1];
      });
    } catch (error) {
      if (!mounted || _selectedMember?['userId'] != userId) return;

      setState(() {
        _memberCampaignUsage = <String, int>{};
        _memberCampaignUsedNights = <String, int>{};
      });

      debugPrint('讀取手動訂單會員優惠資料失敗：$error');
    }
  }

  Future<void> _loadFirstBookingStatus(String userId) async {
    if (userId.isEmpty) {
      if (!mounted || _selectedMember?['userId'] != userId) return;

      setState(() {
        _isFirstBooking = false;
        _firstBookingLoading = false;
      });
      return;
    }

    setState(() {
      _firstBookingLoading = true;
    });

    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('bookings')
              .where('shopId', isEqualTo: widget.shopId)
              .where('userId', isEqualTo: userId)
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

      if (!mounted || _selectedMember?['userId'] != userId) return;

      setState(() {
        _isFirstBooking = !hasValidBooking;
        _firstBookingLoading = false;
      });
    } catch (error) {
      if (!mounted || _selectedMember?['userId'] != userId) return;

      // 查詢失敗時不套用首次預約優惠，避免錯誤折扣。
      setState(() {
        _isFirstBooking = false;
        _firstBookingLoading = false;
      });

      debugPrint('手動訂單判斷首次預約失敗：$error');
    }
  }

  Widget _memberSearchResult(HomeThemeModel theme) {
    return AdminMemberSearchSection(
      theme: theme,
      shopId: widget.shopId,
      keyword: _keyword,
      onSelectMember: (userId, data) async {
        final selectionVersion = ++_memberSelectionVersion;
        final DocumentSnapshot<Map<String, dynamic>> memberDoc =
            await FirebaseFirestore.instance
                .collection('shops')
                .doc(widget.shopId)
                .collection('members')
                .doc(userId)
                .get();

        final dynamic rawCreatedAt = memberDoc.data()?['createdAt'];

        DateTime? memberJoinedAt;

        if (rawCreatedAt is Timestamp) {
          memberJoinedAt = rawCreatedAt.toDate();
        }

        if (!mounted || selectionVersion != _memberSelectionVersion) return;

        setState(() {
          _selectedMember = {'userId': userId, ...data};

          _selectedPetIds.clear();
          _pets.clear();
          _tempPetCatalog.clear();

          _memberJoinedAt = memberJoinedAt;
          _memberCampaignUsage = <String, int>{};
          _memberCampaignUsedNights = <String, int>{};
          _isFirstBooking = false;
          _firstBookingLoading = true;
          _paymentMethod = ShopPaymentMethods.coerceAdminCreateMethod(
            catalog: _paymentCatalog,
            selected: _paymentMethod,
          );

          _step = 0;
        });

        await Future.wait<void>([
          _loadMemberCampaignUsage(userId),
          _loadFirstBookingStatus(userId),
        ]);
      },
    );
  }

  Future<void> _quickCreatePet([HomeThemeModel? theme]) async {
    final member = _selectedMember;
    if (member == null) return;

    final userId = member['userId']?.toString() ?? '';
    if (userId.isEmpty) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => AdminQuickCreatePetDialog(
        theme: theme,
        memberName: (member['name'] ?? '').toString(),
      ),
    );

    if (result == null) return;

    final petId = FirebaseFirestore.instance
        .collection('user_profiles')
        .doc(userId)
        .collection('pets')
        .doc()
        .id;

    if (member['isTempAdminMember'] != true) {
      await FirebaseFirestore.instance
          .collection('user_profiles')
          .doc(userId)
          .collection('pets')
          .doc(petId)
          .set({
            'name': result['name'],

            'breed': result['breed'],
            'gender': result['gender'],
            'age': result['age'],
            'isNeutered': result['isNeutered'],
            'species': result['species'] ?? result['type'],
            'type': result['species'] ?? result['type'],
            'careHabits': result['careHabits'] ?? <String, String>{},
            'vaccineTypes': result['vaccineTypes'] ?? '',
            'medicalStatus': result['medicalStatus'] ?? '',
            'vaccine': result['vaccine'],
            'litterType': result['litterType'],
            'note': result['note'],
            'shopId': widget.shopId,
            'createdFrom': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
    }

    if (!mounted) return;

    setState(() {
      _selectedPetIds.add(petId);
      _pets.add({
        'petId': petId,
        'name': result['name'],

        'breed': result['breed'],
        'gender': result['gender'],
        'age': result['age'],
        'isNeutered': result['isNeutered'],
        'species': result['species'] ?? result['type'],
        'type': result['species'] ?? result['type'],
        'careHabits': result['careHabits'] ?? <String, String>{},
        'vaccineTypes': result['vaccineTypes'] ?? '',
        'medicalStatus': result['medicalStatus'] ?? '',
        'vaccine': result['vaccine'],
        'litterType': result['litterType'],
        'note': result['note'],
      });
      _tempPetCatalog.add(Map<String, dynamic>.from(_pets.last));
    });

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已建立寵物')));
  }

  Widget _petSection(HomeThemeModel theme) {
    return AdminPetSection(
      theme: theme,
      shopId: widget.shopId,
      member: _selectedMember,
      selectedPetIds: _selectedPetIds,
      tempPets: _tempPetCatalog,
      onCreatePet: () => _quickCreatePet(theme),
      onTogglePet: ({required petId, required petData, required selected}) {
        setState(() {
          if (selected) {
            _selectedPetIds.add(petId);

            final exists = _pets.any((p) => p['petId'] == petId);

            if (!exists) {
              _pets.add({'petId': petId, ...petData});
            }
          } else {
            _selectedPetIds.remove(petId);
            _pets.removeWhere((p) => p['petId'] == petId);
          }
        });
      },
    );
  }

  String _formatDate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  Future<FrontCalendarPayload> _buildFrontCalendarPayload({
    required Map<String, dynamic> shop,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return FrontCalendarHelper.buildPayload(
      shopId: widget.shopId,
      shop: shop,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  Widget _dateSection() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: ShopService.instance.streamShop(widget.shopId),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('店家日期設定暫時無法載入，請稍後再試。');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final shop = snapshot.data!;
        return AdminBookingDateSection(
          startDate: _startDate,
          endDate: _endDate,
          theme: HomeBannerService.instance.themeFromShop(shop),
          loadCalendar: (month) => _buildFrontCalendarPayload(
            shop: shop,
            firstDate: DateTime(month.year, month.month, 1),
            lastDate: DateTime(month.year, month.month + 1, 0),
          ),
          onRangeChanged: (start, end) => setState(() {
            if (_startDate != start || _endDate != end) {
              _medicationDraft = {};
              _selectedDailyCareAddonId = null;
            }
            _startDate = start;
            _endDate = end;
          }),
        );
      },
    );
  }

  Widget _roomTypeSection() {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: ShopService.instance.streamShop(widget.shopId),
      builder:
          (BuildContext context, AsyncSnapshot<Map<String, dynamic>?> snap) {
            final HomeThemeModel theme = HomeBannerService.instance
                .themeFromShop(snap.data);
            return AdminBookingRoomTypeSection(
              shopId: widget.shopId,
              startDate: _startDate,
              endDate: _endDate,
              selectedPetIds: _selectedPetIds.toList(),
              selectedRoomType: _selectedRoomType,
              theme: theme,
              onSelectRoomType: (roomType) {
                setState(() {
                  _selectedRoomType = roomType;
                  _selectedDailyCareAddonId = null;
                });
              },
            );
          },
    );
  }

  Widget _addonSection(HomeThemeModel theme) {
    return BookingAddonSection(
      theme: theme,
      showAddons: true,
      onToggleShowAddons: () {},
      selectedPetIds: _selectedPetIds.toList(),
      selectedDepartureAddon: _selectedDepartureAddon,
      selectedValueServices: _selectedValueServices,
      addonTotal: _buildAdminAddons().fold<int>(
        0,
        (amount, item) => amount + ((item['total'] as num?)?.toInt() ?? 0),
      ),
      onToggleCustomService: (item) {
        final name = item['name'].toString();
        setState(() {
          if (_selectedCustomServices.containsKey(name)) {
            _selectedCustomServices.remove(name);
          } else {
            _selectedCustomServices[name] = _selectedPetIds.toList();
          }
        });
      },
      addonLoading: _addonLoading,
      addonData: _addonData,
      pets: _pets,
      selectedTimeAddon: _selectedTimeAddon,
      selectedCustomServices: _selectedCustomServices,
      startDate: _startDate,
      endDate: _endDate,
      selectedDailyTimedServices: _selectedDailyTimedServices,
      onDailyTimedServicesChanged: () {
        setState(() {});
      },
      onSelectTimeAddon: (item) {
        final label = item['label']?.toString() ?? '';
        final price = item['price'] ?? 0;

        setState(() {
          final choice = BookingAddonsHelper.selectTimeAddon(item);
          final selection = choice == null
              ? null
              : <String, dynamic>{
                  ...item,
                  'name': label,
                  'type': 'time',
                  'timeKind': BookingAddonsHelper.isDepartureTimeAddon(item)
                      ? 'departure'
                      : 'arrival',
                  'count': 1,
                  'total': price,
                };
          if (BookingAddonsHelper.isDepartureTimeAddon(item)) {
            _selectedDepartureAddon = selection;
          } else {
            _selectedTimeAddon = selection;
          }
        });
      },
      onToggleValueService: (item) {
        final selected = !_selectedAddonNames.contains(item['name']);
        final name = item['name']?.toString() ?? '';
        final price = item['price'] ?? 0;

        setState(() {
          if (selected) {
            _selectedAddonNames.add(name);
            _selectedValueServices.add({
              ...item,
              'type': 'value',
              'count': 1,
              'total': price,
            });
          } else {
            _selectedAddonNames.remove(name);
            _selectedValueServices.removeWhere((e) => e['name'] == name);
          }
        });
      },
      onToggleCustomPet: (serviceName, petId, selected) {
        setState(() {
          _selectedCustomServices.putIfAbsent(serviceName, () => []);

          if (selected) {
            if (!_selectedCustomServices[serviceName]!.contains(petId)) {
              _selectedCustomServices[serviceName]!.add(petId);
            }
          } else {
            _selectedCustomServices[serviceName]!.remove(petId);
          }
        });
      },
    );
  }

  List<Map<String, dynamic>> _buildAdminAddons() {
    final addons = <Map<String, dynamic>>[];

    for (final option in [
      _selectedTimeAddon,
      _selectedDepartureAddon,
    ].nonNulls) {
      addons.add({...option});
    }

    addons.addAll(
      _selectedValueServices.map((item) {
        final price = item['price'] ?? 0;

        return {
          'id': item['id'],
          'name': item['name'],
          'type': 'value',
          'price': price,
          'count': 1,
          'total': item['total'] ?? price,
          'useInventory': item['useInventory'] == true,
          'inventoryBindings': item['inventoryBindings'] ?? <dynamic>[],
        };
      }),
    );

    _selectedCustomServices.forEach((serviceName, petIds) {
      if (petIds.isEmpty) return;

      final service = List<Map<String, dynamic>>.from(
        _addonData?['customServices'] ?? [],
      ).firstWhere((item) => item['name'] == serviceName, orElse: () => {});

      final price = service['price'] ?? 0;

      addons.add({
        'id': service['id'],
        'name': serviceName,
        'type': 'custom',
        'price': price,
        'count': petIds.length,
        'total': price * petIds.length,
        'petNames': petIds.map((petId) {
          final pet = _pets.firstWhere(
            (p) => p['petId'] == petId,
            orElse: () => {},
          );

          return pet['name'] ?? petId;
        }).toList(),
        'useInventory': service['useInventory'] == true,
        'inventoryBindings': service['inventoryBindings'] ?? <dynamic>[],
      });
    });

    final dailyTimedServices = List<Map<String, dynamic>>.from(
      _addonData?['dailyTimedServices'] ?? [],
    );

    for (final entry in dailyTimedServices.asMap().entries) {
      final serviceIndex = entry.key;
      final service = entry.value;

      final rawServiceId = service['id']?.toString().trim() ?? '';
      final serviceName = service['name']?.toString().trim() ?? '';

      final serviceId = rawServiceId.isNotEmpty
          ? rawServiceId
          : serviceName.isNotEmpty
          ? 'daily_timed_$serviceName'
          : 'daily_timed_$serviceIndex';

      final serviceSelections = _selectedDailyTimedServices[serviceId];

      if (serviceSelections == null || serviceSelections.isEmpty) {
        continue;
      }

      final price = ((service['price'] ?? 0) as num).toInt();

      final timeSlots = List<Map<String, dynamic>>.from(
        service['timeSlots'] ?? [],
      );

      final slotLabels = <String, String>{};

      for (final slot in timeSlots) {
        final slotId = slot['id']?.toString().trim() ?? '';
        final slotLabel = slot['label']?.toString().trim() ?? '';

        if (slotId.isNotEmpty) {
          slotLabels[slotId] = slotLabel.isNotEmpty ? slotLabel : slotId;
        }
      }

      final selections = <Map<String, dynamic>>[];
      var count = 0;

      for (final petEntry in serviceSelections.entries) {
        final petId = petEntry.key;

        final pet = _pets.firstWhere((item) {
          final itemPetId =
              item['petId']?.toString() ?? item['id']?.toString() ?? '';

          return itemPetId == petId;
        }, orElse: () => <String, dynamic>{});

        final petName = pet['name']?.toString().trim().isNotEmpty == true
            ? pet['name'].toString().trim()
            : petId;

        final dates = <Map<String, dynamic>>[];

        final sortedDateEntries = petEntry.value.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));

        for (final dateEntry in sortedDateEntries) {
          final slotIds = dateEntry.value;

          if (slotIds.isEmpty) {
            continue;
          }

          count += slotIds.length;

          dates.add({
            'date': dateEntry.key,
            'slotIds': List<String>.from(slotIds),
            'slotLabels': slotIds
                .map((slotId) => slotLabels[slotId] ?? slotId)
                .toList(),
          });
        }

        if (dates.isNotEmpty) {
          selections.add({'petId': petId, 'petName': petName, 'dates': dates});
        }
      }

      if (count == 0) {
        continue;
      }

      addons.add({
        'serviceId': serviceId,
        'name': serviceName.isNotEmpty ? serviceName : '每日分時段服務',
        'price': price,
        'count': count,
        'total': price * count,
        'selections': selections,
        'type': 'daily_timed',
        'useInventory': service['useInventory'] == true,
        'inventoryBindings': service['inventoryBindings'] ?? <dynamic>[],
      });
    }

    return addons;
  }

  int _calculateDailyTimedTotal() {
    final dailyTimedServices = List<Map<String, dynamic>>.from(
      _addonData?['dailyTimedServices'] ?? [],
    );

    var total = 0;

    for (final entry in dailyTimedServices.asMap().entries) {
      final serviceIndex = entry.key;
      final service = entry.value;

      final rawServiceId = service['id']?.toString().trim() ?? '';
      final serviceName = service['name']?.toString().trim() ?? '';

      final serviceId = rawServiceId.isNotEmpty
          ? rawServiceId
          : serviceName.isNotEmpty
          ? 'daily_timed_$serviceName'
          : 'daily_timed_$serviceIndex';

      final serviceSelections = _selectedDailyTimedServices[serviceId];

      if (serviceSelections == null || serviceSelections.isEmpty) {
        continue;
      }

      final servicePrice = ((service['price'] ?? 0) as num).toInt();

      var selectedCount = 0;

      for (final petSelections in serviceSelections.values) {
        for (final selectedSlotIds in petSelections.values) {
          selectedCount += selectedSlotIds.length;
        }
      }

      total += selectedCount * servicePrice;
    }

    return total;
  }

  Map<String, dynamic> _calculateAdminDiscountInfo({
    required Map<String, dynamic> roomType,
    required int nights,
  }) {
    final basePrice = (roomType['price'] ?? 0) as int;

    final extraPetPrice = (roomType['extraPrice'] ?? 0) as int;
    final extraPetCount = _selectedPetIds.length > 1
        ? _selectedPetIds.length - 1
        : 0;

    final int baseRoomTotal = basePrice * nights;
    final int petTotal = extraPetPrice * extraPetCount * nights;

    int specialDateSurchargeAmount = 0;
    List<Map<String, dynamic>> specialDateSurchargeDetails =
        <Map<String, dynamic>>[];
    bool campaignBlockedBySpecialDate = false;
    bool couponBlockedBySpecialDate = false;
    if (!_specialDateSurchargesLoading &&
        _startDate != null &&
        _endDate != null &&
        _enabledSpecialDateSurcharges.isNotEmpty) {
      final String roomTypeId =
          (_selectedRoomType?['id'] ?? _selectedRoomType?['roomTypeId'] ?? '')
              .toString()
              .trim();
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

    /// 特殊日期加價視為住宿價格的一部分。
    final int roomTotal = baseRoomTotal + specialDateSurchargeAmount;

    final timeTotal =
        ((_selectedTimeAddon?['total'] ?? 0) as int) +
        ((_selectedDepartureAddon?['total'] ?? 0) as int);

    final valueTotal = _selectedValueServices.fold<int>(
      0,
      (sum, item) => sum + ((item['total'] ?? 0) as int),
    );

    final customTotal = _selectedCustomServices.entries.fold<int>(0, (
      sum,
      entry,
    ) {
      final service = List<Map<String, dynamic>>.from(
        _addonData?['customServices'] ?? [],
      ).firstWhere((item) => item['name'] == entry.key, orElse: () => {});

      final price = (service['price'] ?? 0) as int;
      return sum + (price * entry.value.length);
    });

    final dailyTimedTotal = _calculateDailyTimedTotal();
    final int dailyCareTotal = _dailyCareQuote()?.amount ?? 0;

    final originalTotal =
        roomTotal +
        petTotal +
        timeTotal +
        valueTotal +
        customTotal +
        dailyTimedTotal +
        dailyCareTotal;
    if (_applyLongStayDiscount &&
        !campaignBlockedBySpecialDate &&
        !_campaignsLoading &&
        _enabledCampaigns.isNotEmpty &&
        _startDate != null &&
        _endDate != null &&
        nights > 0) {
      final String roomTypeId = (roomType['roomTypeId'] ?? roomType['id'] ?? '')
          .toString();

      final int extraServiceTotal =
          timeTotal +
          valueTotal +
          customTotal +
          dailyTimedTotal +
          dailyCareTotal;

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

              // 👤 手動訂單也使用會員實際首次預約狀態。
              isFirstBooking: !_firstBookingLoading && _isFirstBooking,
              memberCampaignUsage: _memberCampaignUsage,
              memberCampaignUsedNights: _memberCampaignUsedNights,
              memberJoinedAt: _memberJoinedAt,
              // Google 評論尚未有驗證流程。
              hasVerifiedGoogleReview: false,
            ),
          );

      if (bestCampaign != null) {
        final DiscountCampaignModel campaign = bestCampaign.campaign;
        final int discountAmount = bestCampaign.discountAmount;

        String discountBase;

        switch (campaign.applyTarget) {
          case DiscountApplyTarget.room:
            discountBase = 'room';
            break;

          case DiscountApplyTarget.roomAndPet:
            discountBase = 'room_pet';
            break;

          case DiscountApplyTarget.total:
            discountBase = 'total';
            break;
        }

        return <String, dynamic>{
          'originalTotal': originalTotal,
          'baseRoomTotal': baseRoomTotal,
          'specialDateSurchargeAmount': specialDateSurchargeAmount,
          'specialDateSurchargeDetails': specialDateSurchargeDetails,
          'couponBlockedBySpecialDate': couponBlockedBySpecialDate,
          'campaignBlockedBySpecialDate': campaignBlockedBySpecialDate,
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
          'discountPercent': campaign.valueType == DiscountValueType.percent
              ? campaign.discountValue.toInt()
              : 0,
          'discountMinNights': campaign.minimumNights,
          'discountBase': discountBase,
          'finalTotal': (originalTotal - discountAmount)
              .clamp(0, originalTotal)
              .toInt(),

          'discountCampaignId': campaign.id,
          'discountCampaignName': campaign.name,
          'discountCampaignDescription': campaign.description.trim(),
          'discountCampaignType': campaign.type.name,
          'discountValueType': campaign.valueType.name,
          'discountValue': campaign.discountValue,
          'allowCouponTogether': campaign.allowCouponTogether,
        };
      }
    }

    /// 沒有符合新的優惠活動時，不再套用舊版 discountSetting。
    ///
    /// 前後台統一只使用 DiscountCampaign 系統。
    return <String, dynamic>{
      'originalTotal': originalTotal,
      'baseRoomTotal': baseRoomTotal,
      'specialDateSurchargeAmount': specialDateSurchargeAmount,
      'specialDateSurchargeDetails': specialDateSurchargeDetails,
      'couponBlockedBySpecialDate': couponBlockedBySpecialDate,
      'campaignBlockedBySpecialDate': campaignBlockedBySpecialDate,
      'discountAmount': 0,
      'discountUsedNights': 0,
      'remainingDiscountNights': 0,
      'discountPercent': 0,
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

  int _calculateDepositAmount({
    required int roomSubtotal,
    required int finalTotal,
  }) {
    if (!_depositEnabled) {
      return 0;
    }

    final depositBaseAmount = _depositBase == 'room'
        ? roomSubtotal
        : finalTotal;

    int deposit;

    if (_depositRate > 0) {
      deposit = (depositBaseAmount * _depositRate).round();
    } else {
      deposit = _depositAmount;
    }

    if (deposit < 0) {
      deposit = 0;
    }

    if (deposit > finalTotal) {
      deposit = finalTotal;
    }

    return deposit;
  }

  Future<void> _submitBooking() async {
    /// 🔒 防止卡頓連點或其他入口重複呼叫
    if (_submitting) return;
    if (_policyMissing) {
      setState(() => _policyError = true);
      _goToStep(4);
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      final member = _selectedMember;
      final roomType = _selectedRoomType;
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get();

      final shop = shopDoc.data() ?? <String, dynamic>{};
      if (!ShopPermissionService.canCreateOrder(shop)) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ShopPermissionService.restrictedMessage())),
        );

        return;
      }

      final dailyLimit = ShopPlanService.manualBookingDailyLimit(shop);

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final tomorrowStart = todayStart.add(const Duration(days: 1));

      final todayAdminBookings = await FirebaseFirestore.instance
          .collection('bookings')
          .where('shopId', isEqualTo: widget.shopId)
          .where('source', isEqualTo: 'admin')
          .where(
            'createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart),
          )
          .where('createdAt', isLessThan: Timestamp.fromDate(tomorrowStart))
          .get();

      final existingRequest = todayAdminBookings.docs.any(
        (doc) => doc.id == _bookingRequestId,
      );
      if (!existingRequest && todayAdminBookings.docs.length >= dailyLimit) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('免費版每日最多手動新增 $dailyLimit 筆訂單，升級方案即可解除限制')),
        );
        return;
      }

      if (member == null ||
          roomType == null ||
          _startDate == null ||
          _endDate == null) {
        return;
      }

      if (_paymentCatalog.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(ShopPaymentMethods.noMethodsMessage)),
        );

        return;
      }

      if (_paymentMethod == null || _paymentMethod!.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('請選擇付款方式')));

        return;
      }
      if (!ShopPaymentMethods.isAdminCreateSelectable(_paymentMethod!)) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('手動建單請選擇到店付款或銀行轉帳')));
        return;
      }

      String finalUserId = member['userId'] ?? '';

      if (member['isTempAdminMember'] == true) {
        final memberRef = FirebaseFirestore.instance
            .collection('user_profiles')
            .doc(finalUserId);

        final batch = FirebaseFirestore.instance.batch();
        batch.set(memberRef, {
          'name': member['name'],
          'phone': member['phone'],
          'email': '',
          'address': member['address'],
          'emergencyContact': member['emergencyContact'],
          'shopIds': [widget.shopId],
          'createdFrom': 'admin',
          'source': 'admin',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final shopMemberRef = FirebaseFirestore.instance
            .collection('shops')
            .doc(widget.shopId)
            .collection('members')
            .doc(finalUserId);

        batch.set(shopMemberRef, {
          'userId': finalUserId,
          'name': member['name'] ?? '',
          'phone': member['phone'] ?? '',
          'email': member['email'] ?? '',
          'address': member['address'] ?? '',
          'emergencyContact': member['emergencyContact'] ?? {},
          'createdFrom': 'admin',
          'source': 'admin',
          'shopId': widget.shopId,
          'petCount': _pets.length,
          'bookingCount': 0,
          'tags': <String>[],
          'blacklisted': false,
          'blacklistReason': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        for (final pet in _pets) {
          final petId = pet['petId']?.toString() ?? '';

          if (petId.isEmpty) continue;

          final petData = {
            'petId': petId,
            'name': pet['name'] ?? '',

            'breed': pet['breed'] ?? '',
            'gender': pet['gender'] ?? '',
            'age': pet['age'] ?? '',
            'isNeutered': pet['isNeutered'],
            'species': pet['species'] ?? pet['type'],
            'type': pet['species'] ?? pet['type'],
            'careHabits': pet['careHabits'] ?? <String, String>{},
            'vaccineTypes': pet['vaccineTypes'] ?? '',
            'medicalStatus': pet['medicalStatus'] ?? '',
            'vaccine': pet['vaccine'] ?? '',
            'litterType': pet['litterType'] ?? '',
            'note': pet['note'] ?? '',
            'shopId': widget.shopId,
            'createdFrom': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };

          final petRef = memberRef.collection('pets').doc(petId);
          batch.set(petRef, petData);

          final memberPetRef = shopMemberRef.collection('pets').doc(petId);
          batch.set(memberPetRef, petData);
        }

        await batch.commit();
      }
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .collection('members')
          .doc(finalUserId)
          .set({
            'userId': finalUserId,
            'name': member['name'] ?? '',
            'phone': member['phone'] ?? '',
            'email': member['email'] ?? '',
            'address': member['address'] ?? '',
            'emergencyContact': member['emergencyContact'] ?? {},
            'createdFrom': member['createdFrom'] ?? 'admin',
            'shopId': widget.shopId,
            'petCount': _selectedPetIds.length,
            'tags': <String>[],
            'blacklisted': false,
            'blacklistReason': '',
            'updatedAt': FieldValue.serverTimestamp(),
            'lastBookingAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      final nights = _endDate!.difference(_startDate!).inDays;

      final discountInfo = _calculateAdminDiscountInfo(
        roomType: roomType,
        nights: nights,
      );

      final int roomSubtotal =
          (((roomType['price'] ?? 0) as num).toInt() * nights) +
          ((((roomType['extraPrice'] ?? 0) as num).toInt()) *
              (_selectedPetIds.length > 1 ? _selectedPetIds.length - 1 : 0) *
              nights) +
          ((discountInfo['specialDateSurchargeAmount'] ?? 0) as num).toInt();
      final int couponFinal = ((discountInfo['finalTotal'] ?? 0) as num)
          .toInt();
      final finalTotal = PointSettingModel.payableAfterPoints(
        afterCoupon: couponFinal,
        pointAmount: _pointDiscountNtd,
      );

      final calculatedDepositAmount = _calculateDepositAmount(
        roomSubtotal: roomSubtotal,
        finalTotal: finalTotal,
      );

      final medicationSetting = medMap(shop['medicationSetting']);
      final medicationPreferences = medicationSetting['enabled'] == true
          ? _medicationPreferences
          : <Map<String, dynamic>>[];
      final advanceMedication = _advanceMedicationAmount(medicationSetting);
      final bookingDepositAmount = _payAmountType == 'full'
          ? finalTotal + advanceMedication
          : calculatedDepositAmount + advanceMedication;

      final bookingPaymentMethod = _paymentMethod ?? '';
      final Map<String, dynamic> quotedCare =
          await DailyCarePhotoFunctionService.instance.quoteAddon(
            shopId: widget.shopId,
            isDaycare: false,
            offerId: (roomType['roomTypeId'] ?? roomType['id'] ?? '')
                .toString(),
            offerName: (roomType['name'] ?? '').toString(),
            nights: nights,
            addonId: _selectedDailyCareAddonId ?? '',
            startDate: _startDate,
            endDate: _endDate,
          );
      final DailyCareEntitlement localCare = _dailyCareQuoteForSubmit();
      final int quotedCareAmount = ((quotedCare['amount'] ?? 0) as num).toInt();
      if (quotedCareAmount != localCare.amount) {
        throw Exception('照護加購金額與後端核對不一致，請重新選擇後再送出');
      }
      final Map<String, dynamic> careEntitlement = localCare.toMap();
      final List<Map<String, dynamic>> bookingAddons = _buildAdminAddons();
      if (quotedCare['addonLine'] is Map) {
        final Map<String, dynamic> line = Map<String, dynamic>.from(
          quotedCare['addonLine'] as Map,
        );
        line['total'] = quotedCareAmount;
        bookingAddons.add(line);
      }

      final String bookingId = await BookingService.instance.createAdminBooking(
        shopId: widget.shopId,
        userId: finalUserId,
        customerName: member['name'] ?? '',
        customerPhone: member['phone'] ?? '',
        address: member['address'] ?? '',
        emergencyName: member['emergencyContact']?['name'] ?? '',
        emergencyPhone: member['emergencyContact']?['phone'] ?? '',
        emergencyRelation: member['emergencyContact']?['relation'] ?? '',
        emergencyAddress: member['emergencyContact']?['address'] ?? '',
        emergencyPhone2: member['emergencyContact']?['phone2'] ?? '',
        petIds: _selectedPetIds.toList(),

        serviceType: '住宿',

        startDate: _startDate!,
        endDate: _endDate!,
        nights: nights,

        roomId: roomType['roomTypeId'] ?? roomType['id'] ?? '',
        roomName: roomType['name'] ?? '',
        roomTypeName: roomType['name'] ?? '',

        basePrice: (roomType['price'] ?? 0) as int,
        extraPetPrice: (roomType['extraPrice'] ?? 0) as int,
        extraPetCount: _selectedPetIds.length > 1
            ? _selectedPetIds.length - 1
            : 0,
        extraPetTotal:
            ((roomType['extraPrice'] ?? 0) as int) *
            (_selectedPetIds.length > 1 ? _selectedPetIds.length - 1 : 0) *
            nights,
        roomSubtotal: roomSubtotal,
        roomImages: roomType['images'] ?? [],

        totalPrice: couponFinal,
        originalTotal: ((discountInfo['originalTotal'] ?? 0) as num).toInt(),
        specialDateSurchargeAmount:
            ((discountInfo['specialDateSurchargeAmount'] ?? 0) as num).toInt(),

        specialDateSurchargeDetails: List<Map<String, dynamic>>.from(
          discountInfo['specialDateSurchargeDetails'] ?? const <dynamic>[],
        ),
        depositAmount: bookingDepositAmount,
        paymentMethod: bookingPaymentMethod,
        payAmountType: _payAmountType,
        applyLongStayDiscount: _applyLongStayDiscount,
        discountAmount: (discountInfo['discountAmount'] ?? 0) as int,
        discountUsedNights: (discountInfo['discountUsedNights'] ?? 0) as int,
        discountPercent: (discountInfo['discountPercent'] ?? 0) as int,
        discountMinNights: (discountInfo['discountMinNights'] ?? 0) as int,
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

        discountValue: discountInfo['discountValue'] is num
            ? discountInfo['discountValue'] as num
            : 0,

        allowCouponTogether: discountInfo['allowCouponTogether'] == true,
        requestedPoints: _requestedPoints,
        pets: _pets,
        addons: bookingAddons,
        dailyCareEntitlement: careEntitlement,
        policyVersion: _policyVersion,
        policySignMethod: _policyRequired ? (_policySignMethod ?? '') : '',
        policyServiceType: PolicyApplicableService.accommodation,
        adminOrderSource: _adminOrderSource,
        requestId: _bookingRequestId,
        medicationRequest: medicationPreferences.isEmpty
            ? const {}
            : {
                'preferences': medicationPreferences,
                'expectedAdvanceAmount': advanceMedication,
              },
        adminCustomFormAnswers: _adminForm?.shouldCollectAnswers == true
            ? BookingOrderFormAnswers.buildOrderSnapshot(
                form: _adminForm!,
                answersByQuestionId: _adminFormAnswers,
              )?.toCallableMap()
            : null,
        adminPetFormAnswersByPetId: _adminForm?.shouldCollectAnswers == true
            ? BookingOrderFormAnswers.encodeByPetId(
                form: _adminForm!,
                pets: _selectedPets,
                answersByPetId: _adminPetFormAnswers,
              )
            : null,
        note:
            '手動新增訂單｜$_adminOrderSource'
            '${_noteController.text.trim().isEmpty ? '' : '｜${_noteController.text.trim()}'}',
      );

      try {
        final bookingCountSnap = await FirebaseFirestore.instance
            .collection('bookings')
            .where('shopId', isEqualTo: widget.shopId)
            .where('userId', isEqualTo: finalUserId)
            .get();

        await FirebaseFirestore.instance
            .collection('shops')
            .doc(widget.shopId)
            .collection('members')
            .doc(finalUserId)
            .set({
              'bookingCount': bookingCountSnap.docs.length,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      } catch (error) {
        debugPrint('訂單已建立，會員訂單數更新失敗：$error');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('訂單建立成功')));

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AdminBookingRoute.page(
            bookingId: bookingId,
            shopId: widget.shopId,
          ),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('====================');
      debugPrint('建立訂單失敗');
      debugPrint(e.toString());
      debugPrint(stackTrace.toString());
      debugPrint('====================');

      if (mounted) {
        final message = StayBookingFunctionException.from(e);
        final roomUnavailable =
            message.contains('房型') &&
            (message.contains('可用') || message.contains('可連續入住'));
        if (roomUnavailable) {
          setState(() {
            _step = 2;
            _selectedRoomType = null;
          });
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Widget _confirmSection({bool reviewOnly = false}) {
    final nights = _startDate != null && _endDate != null
        ? _endDate!.difference(_startDate!).inDays
        : 0;

    return StreamBuilder<Map<String, dynamic>?>(
      stream: ShopService.instance.streamShop(widget.shopId),
      builder: (context, snapshot) {
        final discountInfo = _selectedRoomType != null && nights > 0
            ? _calculateAdminDiscountInfo(
                roomType: _selectedRoomType!,
                nights: nights,
              )
            : null;

        final medicationSetting = medMap(snapshot.data?['medicationSetting']);
        final advanceMedication = _advanceMedicationAmount(medicationSetting);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AdminCreateBookingConfirmSection(
              reviewOnly: reviewOnly,
              advanceMedicationAmount: advanceMedication,
              medicationEstimate: _medicationPreferences.isEmpty
                  ? null
                  : _medicationEstimate(medicationSetting),
              hasMedication:
                  medicationSetting['enabled'] == true &&
                  _medicationPreferences.isNotEmpty,
              member: _selectedMember,
              roomType: _selectedRoomType,
              startDate: _startDate,
              endDate: _endDate,
              selectedPetIds: _selectedPetIds,
              selectedTimeAddon: _selectedTimeAddon,
              selectedDepartureAddon: _selectedDepartureAddon,
              selectedValueServices: _selectedValueServices,
              selectedCustomServices: _selectedCustomServices,
              selectedDailyTimedServices: _selectedDailyTimedServices,
              dailyCareAmount: _dailyCareQuote()?.amount ?? 0,
              dailyCareEntitlement: _dailyCareQuote(),
              pets: _pets,
              addonData: _addonData,
              adminOrderSource: _adminOrderSource,
              applyLongStayDiscount: _applyLongStayDiscount,
              onApplyLongStayDiscountChanged: (value) {
                final hadPoints = _requestedPoints > 0 || _pointDiscountNtd > 0;
                setState(() {
                  _applyLongStayDiscount = value;
                  _requestedPoints = 0;
                  _pointDiscountNtd = 0;
                });
                if (hadPoints) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('優惠已變更，點數折抵已重設；可回費用頁重新選擇。')),
                  );
                }
              },
              discountInfo: discountInfo,
              noteController: _noteController,
              depositEnabled: _depositEnabled,

              depositAmount: _payAmountType == 'full'
                  ? PointSettingModel.payableAfterPoints(
                          afterCoupon:
                              (discountInfo?['finalTotal'] ?? 0) as int,
                          pointAmount: _pointDiscountNtd,
                        ) +
                        advanceMedication
                  : _calculateDepositAmount(
                          roomSubtotal:
                              ((_selectedRoomType?['price'] ?? 0) as int) *
                              nights,
                          finalTotal: PointSettingModel.payableAfterPoints(
                            afterCoupon:
                                (discountInfo?['finalTotal'] ?? 0) as int,
                            pointAmount: _pointDiscountNtd,
                          ),
                        ) +
                        advanceMedication,

              payAmountType: _payAmountType,

              paymentMethod: _paymentMethod,

              paymentCatalog: _paymentCatalog,
              isManualMember: ShopMemberKind.isManualMember(_selectedMember),
              pointAmount: _pointDiscountNtd,

              onPayAmountTypeChanged: (value) {
                setState(() {
                  _payAmountType = value;
                });
              },

              onPaymentMethodChanged: (value) {
                setState(() {
                  _paymentMethod = value;
                });
              },
              formatDate: _formatDate,
              onOrderSourceChanged: (value) {
                setState(() {
                  _adminOrderSource = value;
                });
              },
            ),
            if (reviewOnly && _policyRequired)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '條款簽署：${PolicySignMethods.label(_policySignMethod ?? '')}',
                ),
              ),
            if (!reviewOnly)
              BookingPointsRedeemSection(
                shopId: widget.shopId,
                userId: (_selectedMember?['userId'] ?? '').toString(),
                channel: 'stay',
                payableAfterCoupon: (discountInfo?['finalTotal'] ?? 0) as int,
                requestedPoints: _requestedPoints,
                onRequestedPointsChanged: (int value) {
                  if (_requestedPoints != value) {
                    setState(() => _requestedPoints = value);
                  }
                },
                onPreview: (int ntd, int used) {
                  if (_pointDiscountNtd != ntd || _requestedPoints != used) {
                    setState(() {
                      _pointDiscountNtd = ntd;
                      _requestedPoints = used;
                    });
                  }
                },
                member: _selectedMember,
              ),
          ],
        );
      },
    );
  }
}
