import '../widgets/booking_detail/booking_detail_stay_services_section.dart';
import '../widgets/booking_detail/booking_detail_care_reports.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_shop_brand.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_tabs.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_booked_services.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
import '../../../core/widgets/booking_care_activity.dart';
import '../../../core/models/booking_service_task.dart';
// 檔案名稱：lib/features/booking/pages/booking_detail_page.dart
// 功能說明：客戶端住宿／安親訂單詳細頁（暖色系、共用元件編排）。
// 安親費用明細由 BookingDetailViewData 依訂單快照組裝，本頁不重算歷史金額。

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:petnest_saas/core/models/create_payment_request_model.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/booking_kind.dart';
import 'package:petnest_saas/core/models/payment_gateway_status.dart';
import 'package:petnest_saas/core/models/policy_applicable_service.dart';
import 'package:petnest_saas/core/models/pre_arrival_guide_model.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/core/services/booking_payment_proof_function_service.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/booking_settlement_function_service.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/booking_service.dart';
import 'package:petnest_saas/core/services/daycare_function_service.dart';
import 'package:petnest_saas/core/services/daily_care_setting_service.dart';
import 'package:petnest_saas/core/services/payment_function_service.dart';
import 'package:petnest_saas/core/services/pre_arrival_guide_service.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/services/shop_policy_history.dart';
import 'package:petnest_saas/core/services/shop_policy_service.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/utils/safe_parse.dart';
import 'package:petnest_saas/features/shop/pages/shop_public_page.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/custom_form/widgets/order_form_answers_view.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_completion_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_points_card.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_customer_pet_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_finance_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_message_preview.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_preparation_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_summary_card.dart';
import 'package:petnest_saas/features/booking/widgets/booking_refund_request_sheet.dart';
import 'package:petnest_saas/features/booking/pages/booking_message_page.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_ui.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';
import 'package:petnest_saas/features/booking/widgets/shop_payment_method_cards.dart';
import 'package:petnest_saas/features/payment/pages/ecpay_payment_page.dart';
import 'package:petnest_saas/features/shop/pages/policy_version_detail_page.dart';
import 'package:petnest_saas/features/shop/widgets/booking/terms_confirmation_sheet.dart';

/// 客戶變更付款方式時只重設待審狀態，不碰歷史付款證據。
class BookingPaymentChoicePatch {
  BookingPaymentChoicePatch._();

  static const List<String> preservedProofKeys = <String>[
    'transferImageUrl',
    'transferImagePath',
    'settlementTopUpTransferImageUrl',
    'settlementTopUpTransferImagePath',
    'paymentProofs',
  ];

  static String depositStatusForMethod(String paymentMethod) {
    if (paymentMethod == PaymentMethodType.bankTransfer) {
      return 'awaiting_proof';
    }
    return 'unpaid';
  }

  static String settlementTopUpStatusForMethod(String paymentMethod) {
    if (paymentMethod == PaymentMethodType.bankTransfer) {
      return 'awaiting_proof';
    }
    return 'selected';
  }

  static Map<String, dynamic> depositFields({
    required String payAmountType,
    required String paymentMethod,
  }) {
    return <String, dynamic>{
      'payAmountType': payAmountType,
      'paymentMethod': paymentMethod,
      'depositStatus': depositStatusForMethod(paymentMethod),
    };
  }

  static Map<String, dynamic> settlementTopUpFields({
    required String paymentMethod,
  }) {
    return <String, dynamic>{
      'settlementTopUpMethod': paymentMethod,
      'settlementTopUpStatus': settlementTopUpStatusForMethod(paymentMethod),
    };
  }

  static Map<String, dynamic> applyToBooking({
    required Map<String, dynamic> booking,
    required Map<String, dynamic> patch,
  }) {
    final Map<String, dynamic> next = Map<String, dynamic>.from(booking);
    next.addAll(patch);
    return next;
  }
}

class BookingDetailPage extends StatelessWidget {
  const BookingDetailPage({
    super.key,
    required this.data,
    required this.docId,
    this.showCare = false,
    this.showPayment = false,
    this.initialTab,
    this.initialServiceSection = 0,
  });
  final bool showCare, showPayment;
  final BookingDetailTab? initialTab;
  final int initialServiceSection;

  final Map<String, dynamic> data;
  final String docId;

  @override
  Widget build(BuildContext context) {
    return ShopFrontendThemeScope(
      shopId: SafeParse.parseString(data['shopId']),
      builder: (BuildContext context) {
        return BookingDetailMilkTeaScope(
          child: _BookingDetailBody(
            data: data,
            docId: docId,
            showCare: showCare,
            showPayment: showPayment,
            initialTab: initialTab,
            initialServiceSection: initialServiceSection,
          ),
        );
      },
    );
  }
}

class _BookingDetailBody extends StatefulWidget {
  const _BookingDetailBody({
    required this.data,
    required this.docId,
    this.showCare = false,
    this.showPayment = false,
    this.initialTab,
    this.initialServiceSection = 0,
  });
  final bool showCare, showPayment;
  final BookingDetailTab? initialTab;
  final int initialServiceSection;

  final Map<String, dynamic> data;
  final String docId;

  @override
  State<_BookingDetailBody> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<_BookingDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: BookingDetailTab.values.length,
    initialIndex:
        widget.initialTab?.index ??
        (widget.showPayment
            ? BookingDetailTab.payment.index
            : widget.showCare
            ? BookingDetailTab.services.index
            : 0),
    vsync: this,
  );
  final TextEditingController _last5Controller = TextEditingController();
  final FocusNode _last5FocusNode = FocusNode();
  final GlobalKey _messageSectionKey = GlobalKey();
  final GlobalKey _financeKey = GlobalKey();
  final GlobalKey _paymentActionKey = GlobalKey();
  late bool _focusPaymentAction = widget.showPayment;
  final ScrollController _scrollController = ScrollController();
  bool _loading = false;
  bool _creatingPayment = false;
  Uint8List? _selectedProofBytes;
  ({String url, String path, String id, String purpose})? _pendingProof;
  bool _autoCancelling = false;
  Timer? _expireTimer;
  Future<DailyCareSettingModel>? _dailyCareSettingFuture;
  Future<PreArrivalGuideModel>? _guideFuture;
  String? _guideShopKey;

  @override
  void dispose() {
    _tabs.dispose();
    _expireTimer?.cancel();
    _last5Controller.dispose();
    _last5FocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.docId)
          .snapshots(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
          ) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return Scaffold(
                backgroundColor: BookingDetailUi.of(context).background,
                appBar: AppBar(
                  title: const Text('訂單詳細'),
                  backgroundColor: BookingDetailUi.of(context).background,
                ),
                body: const Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Scaffold(
                backgroundColor: BookingDetailUi.of(context).background,
                appBar: AppBar(
                  title: const Text('訂單詳細'),
                  backgroundColor: BookingDetailUi.of(context).background,
                ),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('訂單載入失敗'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => setState(() {}),
                        child: const Text('重試'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final DocumentSnapshot<Map<String, dynamic>>? doc = snapshot.data;
            if (doc == null || !doc.exists || doc.data() == null) {
              return Scaffold(
                backgroundColor: BookingDetailUi.of(context).background,
                appBar: AppBar(
                  title: const Text('訂單詳細'),
                  backgroundColor: BookingDetailUi.of(context).background,
                ),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('找不到訂單'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('返回'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final Map<String, dynamic> data = SafeParse.parseMap(doc.data());
            final BookingDetailViewData view =
                BookingDetailViewData.fromBooking(
                  data: data,
                  docId: widget.docId,
                );
            final String shopId = SafeParse.parseString(data['shopId']);
            final String transferLast5 = SafeParse.parseString(
              data['transferLast5'],
            );
            if (_last5Controller.text.isEmpty && transferLast5.isNotEmpty) {
              _last5Controller.text = transferLast5;
            }
            if (_isDepositExpired(data)) {
              if (!view.isDaycare) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _autoCancelExpiredBooking(data);
                });
              }
            } else {
              _scheduleDepositExpireCheck(data, isDaycare: view.isDaycare);
            }
            _dailyCareSettingFuture ??= _loadDailyCareSetting(shopId);
            final String guideKey = '$shopId:${view.kind}';
            if (_guideShopKey != guideKey) {
              _guideShopKey = guideKey;
              _guideFuture = PreArrivalGuideService.instance.getCustomerGuide(
                shopId: shopId,
                serviceType: view.kind,
              );
            }

            return Scaffold(
              backgroundColor: BookingDetailUi.of(context).background,
              appBar: AppBar(
                backgroundColor: BookingDetailUi.of(context).background,
                leading: IconButton(
                  icon: const Icon(Icons.home_rounded),
                  tooltip: '回首頁',
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      storefrontPageRoute(
                        context,
                        builder: (_) => ShopPublicPage(shopId: shopId),
                      ),
                      (Route<dynamic> route) => false,
                    );
                  },
                ),
                title: Text(view.pageTitle),
                actions: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 168),
                    child: InkWell(
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: view.bookingCode),
                        );
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已複製訂單編號')),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                view.bookingCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: BookingDetailUi.of(context).text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.copy,
                              size: 16,
                              color: BookingDetailUi.of(context).muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: FutureBuilder<DailyCareSettingModel>(
                future: _dailyCareSettingFuture,
                builder: (context, careSnapshot) {
                  final setting = careSnapshot.data;
                  final showReports =
                      setting != null &&
                      BookingDetailCareReports.isAvailable(view, setting);
                  return BookingDetailTabs(
                    care: showReports
                        ? BookingDetailCareReports(
                            view: view,
                            setting: setting,
                            bookingId: widget.docId,
                          )
                        : null,
                    brand: BookingDetailShopBrand(booking: data),
                    controller: _tabs,
                    overviewController: _scrollController,
                    view: view,
                    overview: LayoutBuilder(
                      builder: (context, constraints) {
                        final summary = BookingDetailSummaryCard(
                          view: view,
                          onOpenCare: () => _tabs.index = showReports
                              ? BookingDetailTab.care.index
                              : BookingDetailTab.services.index,
                          onCancel: () => _onCancel(view),
                          onOpenPayment: () {
                            _focusPaymentAction = true;
                            _scrollToFinance();
                          },
                          onContactShop: _scrollToMessageSection,
                          onRequestRefund: () => _onRequestRefund(view),
                        );
                        final next = <Widget>[
                          if (BookingServiceTask.fromBooking(
                                view.raw,
                              ).isNotEmpty ||
                              SafeParse.parseMap(
                                view.raw['medication'],
                              ).isNotEmpty ||
                              SafeParse.parseMap(
                                view.raw['medicationRequest'],
                              ).isNotEmpty)
                            BookingDetailCard(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.event_available_outlined,
                                ),
                                title: const Text('照護時程與結果'),
                                subtitle: const Text('查看用藥、陪玩與服務紀錄'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _tabs.index =
                                    BookingDetailTab.services.index,
                              ),
                            ),
                          FutureBuilder<PreArrivalGuideModel>(
                            future: _guideFuture,
                            builder: (context, snapshot) =>
                                BookingDetailGuideEntry(
                                  view: view,
                                  guide: snapshot.data,
                                ),
                          ),
                          BookingDetailPreparationSection(
                            view: view,
                            onOpenTerms: () => _openTerms(view),
                            onOpenPayment: _scrollToFinance,
                          ),
                          BookingDetailMessagePreview(
                            view: view,
                            bookingId: widget.docId,
                            sectionKey: _messageSectionKey,
                          ),
                          BookingDetailCompletionSection(
                            showNote: false,
                            view: view,
                            bookingId: widget.docId,
                          ),
                        ];
                        if (constraints.maxWidth < 760) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [summary, ...next],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: summary),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: next,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    guests: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookingDetailCustomerPetSection(
                          data: data,
                          view: view,
                          showFullDetails: true,
                        ),
                        if (view.showCustomerSubmitFormOnCustomerPage)
                          OrderFormAnswersView(
                            orderRaw: view.customerSubmitFormRaw,
                            petAnswersByPetId: view.customerPetFormAnswers,
                            pets: view.pets,
                            theme: ShopFrontendTheme.of(context).home,
                            orderTitle: '訂單資訊',
                            collapsible: false,
                            initiallyExpanded: false,
                          ),
                        if (view.showCustomerNote)
                          BookingDetailCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const BookingDetailSectionTitle('預約備註'),
                                const SizedBox(height: 8),
                                Text(view.customerNote),
                              ],
                            ),
                          ),
                      ],
                    ),
                    services: CustomerCareSections(
                      initialSection: widget.initialServiceSection,
                      reports: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BookingCareActivity(
                            bookingId: widget.docId,
                            booking: view.raw,
                            recordedOnly: false,
                          ),
                          BookingDetailStayServicesSection(
                            view: view,
                            bookingId: widget.docId,
                            daycareCareEnabled:
                                setting?.daycareEnabled ?? false,
                          ),
                        ],
                      ),
                      medication: _customerMedicationPanel(view),
                      addons: BookingDetailBookedServices(view: view),
                    ),
                    payment: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: shopId.isEmpty
                              ? const Stream.empty()
                              : FirebaseFirestore.instance
                                    .collection('shops')
                                    .doc(shopId)
                                    .snapshots(),
                          builder:
                              (
                                BuildContext context,
                                AsyncSnapshot<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >
                                shopSnapshot,
                              ) {
                                final Map<String, dynamic> shopData =
                                    SafeParse.parseMap(
                                      shopSnapshot.data?.data(),
                                    );
                                final ShopPaymentCatalog catalog =
                                    BookingSettlementMath.isSettlementConfirmed(
                                      view.raw,
                                    )
                                    ? ShopPaymentMethods.settlementTopUpCatalog(
                                        shopData: shopData,
                                        serviceType: view.isDaycare
                                            ? PolicyApplicableService.daycare
                                            : PolicyApplicableService
                                                  .accommodation,
                                      )
                                    : ShopPaymentMethods.resolve(
                                        shopData: shopData,
                                        serviceType: view.isDaycare
                                            ? PolicyApplicableService.daycare
                                            : PolicyApplicableService
                                                  .accommodation,
                                        daycareDepositType:
                                            SafeParse.parseString(
                                              view.raw['daycareDepositType'] ??
                                                  view.raw['depositType'],
                                            ),
                                      );
                                final BookingDetailShopPaymentFlags flags =
                                    BookingDetailShopPaymentFlags(
                                      catalog: catalog,
                                      bookingAllowsOnlinePayment:
                                          view.canCreateOnlinePaymentCandidate,
                                    );
                                if (_focusPaymentAction &&
                                    _tabs.index ==
                                        BookingDetailTab.payment.index &&
                                    (view.showBankTransferForm ||
                                        shopSnapshot.connectionState !=
                                            ConnectionState.waiting)) {
                                  _focusPaymentAction = false;
                                  _schedulePaymentScroll();
                                }
                                return KeyedSubtree(
                                  key: _financeKey,
                                  child: BookingDetailFinanceSection(
                                    paymentActionKey: _paymentActionKey,
                                    showFeeDetailsInitially: true,
                                    onCancel: () => _onCancel(view),
                                    onOpenServices: () => _tabs.index =
                                        BookingDetailTab.services.index,
                                    view: view,
                                    bookingId: widget.docId,
                                    shopFlags: flags,
                                    last5Controller: _last5Controller,
                                    loading: _loading,
                                    creatingPayment: _creatingPayment,
                                    onUploadImage: _uploadImage,
                                    hasPendingProof: _pendingProof != null,
                                    selectedProofBytes: _selectedProofBytes,
                                    onSubmitDeposit: _submitDeposit,
                                    onDeleteTransferImage:
                                        _remindPaymentProofCannotDelete,
                                    onChangePayment: () =>
                                        _showChangePaymentSheet(
                                          booking: data,
                                          flags: flags,
                                        ),
                                    onPayOnline: () =>
                                        PaymentMethodType.isOnlinePayment(
                                              view.paymentMethod,
                                            ) &&
                                            catalog.isEnabled(
                                              view.paymentMethod,
                                            )
                                        ? _createRemainingPayment(
                                            booking: data,
                                            paymentMethod: view.paymentMethod,
                                          )
                                        : _showOnlinePaymentMethodSheet(
                                            booking: data,
                                            flags: flags,
                                          ),
                                  ),
                                );
                              },
                        ),
                        BookingDetailPointsCard(booking: data),
                      ],
                    ),
                  );
                },
              ),
            );
          },
    );
  }

  Widget _customerMedicationPanel(BookingDetailViewData view) {
    Widget panel([Map<String, dynamic> reference = const {}]) =>
        BookingMedicationPanel(
          bookingId: widget.docId,
          booking: view.raw,
          customerDetails: true,
          referencePricing: reference,
        );

    final medication = SafeParse.parseMap(view.raw['medication']);
    final request = SafeParse.parseMap(view.raw['medicationRequest']);
    if (view.shopId.isEmpty || medication.isNotEmpty || request.isEmpty) {
      return panel();
    }
    // Historical requests may predate server-side rate snapshots.
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(view.shopId)
          .snapshots(),
      builder: (context, snapshot) => panel(
        SafeParse.parseMap(snapshot.data?.data()?['medicationSetting']),
      ),
    );
  }

  Future<DailyCareSettingModel> _loadDailyCareSetting(String shopId) async {
    if (shopId.trim().isEmpty) {
      return const DailyCareSettingModel();
    }
    return DailyCareSettingService.instance.getSetting(shopId.trim());
  }

  Future<void> _onRequestRefund(BookingDetailViewData view) async {
    await showBookingRefundRequestSheet(
      context: context,
      shopId: view.shopId,
      cancellation: true,
      paymentUnderReview: const [
        'pending',
        'pending_review',
      ].contains(view.depositStatus),
      onGoToMessages: () {
        _scrollToMessageSection();
        Navigator.push<void>(
          context,
          storefrontPageRoute<void>(
            context,
            builder: (_) => BookingMessagePage(
              bookingId: widget.docId,
              bookingStatus: view.status,
              senderType: 'customer',
              shopId: view.shopId,
              autofocusInput: true,
            ),
          ),
        );
      },
    );
  }

  void _scrollToMessageSection() {
    _tabs.index = BookingDetailTab.overview.index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? target = _messageSectionKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
        return;
      }
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _scrollToFinance() {
    _tabs.index = BookingDetailTab.payment.index;
    _schedulePaymentScroll(exact: _focusPaymentAction);
  }

  void _schedulePaymentScroll({bool exact = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _tabs.index != BookingDetailTab.payment.index) return;
      final BuildContext? target =
          (exact ? _paymentActionKey.currentContext : null) ??
          _financeKey.currentContext;
      if (target == null) {
        return;
      }
      Scrollable.ensureVisible(
        target,
        alignment: exact ? 0.22 : 0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _onCancel(BookingDetailViewData view) async {
    if (view.contactShopInsteadOfCancel) {
      await _onRequestRefund(view);
      return;
    }
    if (view.paidCancelNeedsRefundHint) {
      final bool? go = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('取消訂單'),
            content: const Text('取消訂單不會自動完成退款。付款退款狀態請聯絡店家。'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('返回'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('繼續取消'),
              ),
            ],
          );
        },
      );
      if (go != true) {
        return;
      }
    }
    if (!context.mounted) {
      return;
    }
    final String? cancelReason = await _showCancelReasonDialog(context);
    if (cancelReason == null || !context.mounted) {
      return;
    }
    await BookingService.instance.cancelBooking(
      bookingId: widget.docId,
      cancelReason: cancelReason,
      cancelBy: 'customer',
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('訂單已取消')));
  }

  Future<void> _openTerms(BookingDetailViewData view) async {
    if (view.termsState == BookingDetailTermsState.needsReconfirm) {
      await showTermsConfirmationSheet(
        context: context,
        shopId: SafeParse.parseString(view.raw['shopId']),
        theme: ShopFrontendTheme.of(context).home,
        serviceType: view.isDaycare
            ? PolicyApplicableService.daycare
            : PolicyApplicableService.accommodation,
      );
      return;
    }
    final String shopId = SafeParse.parseString(view.raw['shopId']);
    final String serviceType = view.isDaycare
        ? PolicyApplicableService.daycare
        : PolicyApplicableService.accommodation;
    final String preferred = SafeParse.parseString(
      view.raw['termsVersionDocumentId'] ?? view.raw['policyVersionId'],
    );
    if (shopId.isEmpty || view.termsVersion <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('舊訂單／尚無條款確認紀錄')));
      return;
    }
    final Map<String, dynamic> snapshot = await ShopPolicyService.instance
        .loadPolicyVersionSnapshot(
          shopId: shopId,
          serviceType: serviceType,
          version: view.termsVersion,
          preferredDocumentId: preferred,
        );
    if (!mounted) {
      return;
    }
    if (snapshot.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ShopPolicyHistory.notFoundMessage(serviceType))),
      );
      return;
    }
    Navigator.push(
      context,
      storefrontPageRoute<void>(
        context,
        builder: (_) =>
            PolicyVersionDetailPage(data: snapshot, serviceType: serviceType),
      ),
    );
  }

  Future<void> _showOnlinePaymentMethodSheet({
    required Map<String, dynamic> booking,
    required BookingDetailShopPaymentFlags flags,
  }) async {
    if (_creatingPayment) {
      return;
    }
    final String? selectedMethod = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext bottomSheetContext) {
        Widget tile({
          required String method,
          required String title,
          required String subtitle,
          required IconData icon,
        }) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Icon(icon)),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(bottomSheetContext, method),
          );
        }

        final List<Widget> tiles = <Widget>[];
        if (flags.linePayEnabled) {
          tiles.add(
            tile(
              method: PaymentMethodType.linePay,
              title: 'LINE Pay',
              subtitle: '前往 LINE Pay 官方頁面付款',
              icon: Icons.payment,
            ),
          );
        }
        if (flags.creditCardEnabled) {
          tiles.add(
            tile(
              method: PaymentMethodType.creditCard,
              title: '信用卡',
              subtitle: '前往綠界信用卡付款頁',
              icon: Icons.credit_card,
            ),
          );
        }
        if (flags.atmEnabled) {
          tiles.add(
            tile(
              method: PaymentMethodType.atm,
              title: 'ATM 虛擬帳號',
              subtitle: '取得 ATM 繳費帳號',
              icon: Icons.account_balance,
            ),
          );
        }
        if (flags.cvsEnabled) {
          tiles.add(
            tile(
              method: PaymentMethodType.convenienceStoreCode,
              title: '超商代碼',
              subtitle: '取得超商繳費代碼',
              icon: Icons.storefront_outlined,
            ),
          );
        }
        if (tiles.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Text('店家目前未開放線上付款方式'),
          );
        }
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  '選擇付款方式',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...tiles,
                TextButton(
                  onPressed: () => Navigator.pop(bottomSheetContext),
                  child: const Text('取消'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selectedMethod == null || !mounted) {
      return;
    }
    await _createRemainingPayment(
      booking: booking,
      paymentMethod: selectedMethod,
    );
  }

  Future<void> _showChangePaymentSheet({
    required Map<String, dynamic> booking,
    required BookingDetailShopPaymentFlags flags,
  }) async {
    if (!BookingPaymentStatus.canChangePaymentChoice(booking)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('目前狀態不可變更付款')));
      return;
    }
    final BookingDetailViewData view = BookingDetailViewData.fromBooking(
      data: booking,
      docId: widget.docId,
    );
    String amountType = view.payAmountType == 'full' ? 'full' : 'deposit';
    if (view.depositAmount <= 0) {
      amountType = 'full';
    }
    String method = ShopPaymentMethods.normalizeMethodId(view.paymentMethod);
    if (!flags.catalog.isEnabled(method)) {
      method = flags.catalog.methodIds.isEmpty
          ? ''
          : flags.catalog.methodIds.first;
    }
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) {
            Widget amountChip({required String value, required String title}) {
              final bool selected = amountType == value;
              return Expanded(
                child: InkWell(
                  onTap: () => setSheet(() => amountType = value),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).dividerColor,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }

            final int remaining = view.remainingAmount;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                20 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      '變更付款方式／付款金額',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('不會更改訂單總額、方案價格或既有付款期限。'),
                    if (view.depositAmount > 0) ...<Widget>[
                      const SizedBox(height: 12),
                      const Text('付款金額'),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          amountChip(
                            value: 'deposit',
                            title: '先付訂金 NT\$ ${view.depositAmount}',
                          ),
                          const SizedBox(width: 8),
                          amountChip(
                            value: 'full',
                            title: '一次付清尚餘全額 NT\$ $remaining',
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text('付款方式'),
                    ShopPaymentMethodCards(
                      catalog: flags.catalog,
                      selectedMethod: method,
                      onSelected: (String id) => setSheet(() => method = id),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed:
                            flags.catalog.isEmpty ||
                                !flags.catalog.isEnabled(method)
                            ? null
                            : () => Navigator.pop(sheetContext, true),
                        child: const Text('儲存變更'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (saved != true || !mounted) {
      return;
    }
    await _applyPaymentChoice(
      booking: booking,
      payAmountType: amountType,
      paymentMethod: method,
      catalog: flags.catalog,
    );
  }

  Future<void> _applyPaymentChoice({
    required Map<String, dynamic> booking,
    required String payAmountType,
    required String paymentMethod,
    required ShopPaymentCatalog catalog,
  }) async {
    if (!BookingPaymentStatus.canChangePaymentChoice(booking)) {
      return;
    }
    if (!catalog.isEnabled(paymentMethod)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(ShopPaymentMethods.noMethodsMessage)),
      );
      return;
    }
    final String shopId = SafeParse.parseString(booking['shopId']);
    try {
      setState(() {
        _loading = true;
      });
      await BookingSettlementFunctionService.instance
          .changeCustomerPaymentMethod(
            shopId: shopId,
            bookingId: widget.docId,
            paymentMethod: paymentMethod,
            payAmountType: BookingSettlementMath.isSettlementConfirmed(booking)
                ? ''
                : payAmountType,
          );
      if (!mounted) {
        return;
      }
      final bool settlementTopUp = BookingSettlementMath.isSettlementConfirmed(
        booking,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(settlementTopUp ? '已更新補款方式' : '已更新付款方式／付款金額')),
      );
      if (PaymentMethodType.isOnlinePayment(paymentMethod)) {
        final Map<String, dynamic> next =
            BookingPaymentChoicePatch.applyToBooking(
              booking: booking,
              patch: settlementTopUp
                  ? BookingPaymentChoicePatch.settlementTopUpFields(
                      paymentMethod: paymentMethod,
                    )
                  : BookingPaymentChoicePatch.depositFields(
                      payAmountType: payAmountType,
                      paymentMethod: paymentMethod,
                    ),
            );
        final BookingDetailViewData nextView =
            BookingDetailViewData.fromBooking(data: next, docId: widget.docId);
        if (nextView.dueNowAmount > 0) {
          await _createRemainingPayment(
            booking: next,
            paymentMethod: paymentMethod,
          );
        }
      }
    } on DaycareFunctionException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(DaycareFunctionException.from(error))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _createRemainingPayment({
    required Map<String, dynamic> booking,
    required String paymentMethod,
  }) async {
    if (_creatingPayment) {
      return;
    }
    final BookingDetailViewData view = BookingDetailViewData.fromBooking(
      data: booking,
      docId: widget.docId,
    );
    final String shopId = SafeParse.parseString(booking['shopId']);
    if (shopId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('找不到店家資料。')));
      return;
    }
    if (!PaymentMethodType.isOnlinePayment(paymentMethod)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請選擇有效的線上付款方式。')));
      return;
    }
    if (view.dueNowAmount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('這筆訂單目前沒有待支付金額。')));
      return;
    }
    final bool payDeposit =
        !BookingSettlementMath.isSettlementConfirmed(view.raw) &&
        view.payAmountType != 'full' &&
        view.depositAmount > 0 &&
        !BookingPaymentStatus.isDepositConfirmed(view.raw);
    final String amountType = payDeposit
        ? PaymentAmountType.deposit
        : PaymentAmountType.full;
    final String paymentPurpose;
    if (BookingSettlementMath.isSettlementConfirmed(view.raw)) {
      paymentPurpose = PaymentPurpose.balance;
    } else if (payDeposit) {
      paymentPurpose = PaymentPurpose.deposit;
    } else if (view.paidAmount > 0) {
      paymentPurpose = PaymentPurpose.balance;
    } else {
      paymentPurpose = PaymentPurpose.full;
    }
    final String paymentRequestId = FirebaseFirestore.instance
        .collection('payments')
        .doc()
        .id;
    setState(() {
      _creatingPayment = true;
    });
    try {
      final paymentResult = await PaymentFunctionService.instance.createPayment(
        request: CreatePaymentRequestModel(
          shopId: shopId,
          bookingId: widget.docId,
          paymentMethod: paymentMethod,
          amountType: amountType,
          paymentPurpose: paymentPurpose,
          amount: view.dueNowAmount,
          requestId: paymentRequestId,
        ),
      );
      if (!mounted) {
        return;
      }
      if (!paymentResult.hasPaymentPage) {
        throw const PaymentFunctionException(
          code: 'missing-payment-html',
          message: '線上付款頁資料不完整，請稍後再試。',
        );
      }
      await Navigator.push(
        context,
        storefrontPageRoute<void>(
          context,
          builder: (_) => EcpayPaymentPage(
            paymentHtml: paymentResult.paymentHtml,
            paymentUrl: paymentResult.paymentUrl,
            paymentMethod: paymentResult.paymentMethod,
            paymentId: paymentResult.paymentId,
            bookingId: widget.docId,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      final String message = error is PaymentFunctionException
          ? error.message
          : error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _creatingPayment = false;
        });
      }
    }
  }

  Future<String?> _showCancelReasonDialog(BuildContext context) async {
    String selectedReason = '客戶自行取消';
    final TextEditingController otherReasonController = TextEditingController();
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('取消訂單原因'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    value: selectedReason,
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem(value: '客戶自行取消', child: Text('客戶自行取消')),
                      DropdownMenuItem(value: '行程變更', child: Text('行程變更')),
                      DropdownMenuItem(value: '重複預約', child: Text('重複預約')),
                      DropdownMenuItem(
                        value: '改用其他付款方式',
                        child: Text('改用其他付款方式'),
                      ),
                      DropdownMenuItem(value: '其他', child: Text('其他')),
                    ],
                    onChanged: (String? value) {
                      setDialogState(() {
                        selectedReason = value ?? '客戶自行取消';
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: '取消原因',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (selectedReason == '其他') ...<Widget>[
                    const SizedBox(height: 12),
                    TextField(
                      controller: otherReasonController,
                      decoration: const InputDecoration(
                        labelText: '其他原因',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('返回'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final String reason = selectedReason == '其他'
                        ? otherReasonController.text.trim()
                        : selectedReason;
                    if (reason.isEmpty) {
                      return;
                    }
                    Navigator.pop(context, reason);
                  },
                  child: const Text('確認取消'),
                ),
              ],
            );
          },
        );
      },
    );
    otherReasonController.dispose();
    return result;
  }

  Future<void> _submitDeposit() async {
    if (_loading) return;
    final last5 = _last5Controller.text.trim();
    setState(() => _loading = true);
    try {
      final bookingData = SafeParse.parseMap(
        (await FirebaseFirestore.instance
                .collection('bookings')
                .doc(widget.docId)
                .get())
            .data(),
      );
      if (!mounted) return;
      final settled = BookingSettlementMath.isSettlementConfirmed(bookingData);
      final initial = BookingPaymentStatus.initialPaymentChoice(bookingData);
      if (!settled && initial.settled) throw StateError('這筆付款已確認，無法重新回傳');
      final purpose = settled ? 'balance' : initial.purpose;
      final amount = settled
          ? BookingSettlementMath.remainingDue(data: bookingData)
          : initial.amount;
      var pending = _pendingProof;
      if (pending != null && pending.purpose != purpose) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('應付項目已變更，請重新選擇對應的轉帳證明。')));
        return;
      }
      final bytes = _selectedProofBytes;
      if (!settled &&
          bookingData['depositStatus'] == 'needs_correction' &&
          bytes == null &&
          pending == null) {
        throw StateError('請重新選擇正確的轉帳照片再送出');
      }

      final hasPhoto =
          bytes != null ||
          pending != null ||
          BookingPaymentProof.hasImageForPurpose(bookingData, purpose);
      final validLast5 = RegExp(r'^\d{5}$').hasMatch(last5);
      final accountName = SafeParse.parseString(bookingData['accountName']);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('請核對轉帳資訊'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('收款戶名：${accountName.isEmpty ? '未提供，請向店家確認' : accountName}'),
              Text('轉帳後五碼：${last5.isEmpty ? '尚未填寫' : last5}'),
              const SizedBox(height: 12),
              const Text(
                '請核對銀行畫面顯示的收款戶名。若只顯示部分字元，請核對可見字元。戶名不符或有疑問時，請返回並透過訂單聯絡店家。',
              ),
              if (bytes != null)
                BankTransferProofPreview(
                  bytes: bytes,
                  accountName: accountName,
                ),
              if (!hasPhoto) const Text('這次只送出轉帳後五碼。'),
              if (!validLast5) const Text('請返回填寫正確的轉帳後五碼。'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('返回核對'),
            ),
            FilledButton(
              onPressed: validLast5
                  ? () => Navigator.pop(dialogContext, true)
                  : null,
              child: const Text('已核對，送出付款資料'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (pending == null && bytes != null) {
        final stamp = DateTime.now().millisecondsSinceEpoch.toString();
        final ref = FirebaseStorage.instance
            .ref()
            .child('booking_images')
            .child(widget.docId)
            .child('$stamp.jpg');
        await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
        pending = (
          url: await ref.getDownloadURL(),
          path: ref.fullPath,
          id: '${purpose}_$stamp',
          purpose: purpose,
        );
        _pendingProof = pending;
      }
      await BookingPaymentProofFunctionService.instance.append(
        bookingId: widget.docId,
        imageUrl: pending?.url ?? '',
        storagePath: pending?.path ?? '',
        proofId: pending?.id ?? '',
        purpose: purpose,
        last5: last5,
        amount: amount,
      );
      _pendingProof = null;
      _selectedProofBytes = null;
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('付款資料已送出')));
    } catch (error, stack) {
      BookingPaymentProofFunctionService.debugFail(
        error,
        stack,
        stage: 'submitPaymentProof',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(BookingPaymentProofFunctionService.userMessage(error)),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _uploadImage() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 75,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('圖片太大，請選擇 5MB 以下的圖片')));
        return;
      }
      _selectedProofBytes = bytes;
      _pendingProof = null;
    } catch (error, stack) {
      BookingPaymentProofFunctionService.debugFail(
        error,
        stack,
        stage: 'pickImage',
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('無法讀取照片，請重新選擇。')));
      }
      return;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (mounted) await _submitDeposit();
  }

  Future<void> _remindPaymentProofCannotDelete(String _) async {
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('無法刪除付款證據'),
        content: const Text('已送出的付款照片僅供對帳，無法刪除。請由店家核對、拒絕或保留紀錄。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  bool _needDepositPayment(Map<String, dynamic> data) {
    if (!BookingPaymentStatus.showPaymentDeadline(data) &&
        BookingKind.resolve(data) == BookingKind.daycare) {
      return false;
    }
    final int depositAmount = SafeParse.parseMoney(data['depositAmount']);
    final String paymentMethod = SafeParse.parseString(data['paymentMethod']);
    final String depositStatus = SafeParse.parseString(data['depositStatus']);
    final String status = SafeParse.parseString(data['status']);
    return depositAmount > 0 &&
        (paymentMethod == 'transfer' || paymentMethod == 'cash') &&
        depositStatus != 'pending' &&
        depositStatus != 'pending_review' &&
        depositStatus != 'confirmed' &&
        status != 'cancelled';
  }

  bool _isDepositExpired(Map<String, dynamic> data) {
    if (!_needDepositPayment(data)) {
      return false;
    }
    final DateTime? expireAt = SafeParse.parseDate(data['depositExpireAt']);
    if (expireAt == null) {
      return false;
    }
    return DateTime.now().isAfter(expireAt);
  }

  Future<void> _autoCancelExpiredBooking(Map<String, dynamic> data) async {
    if (_autoCancelling) {
      return;
    }
    _autoCancelling = true;
    try {
      await BookingService.instance.cancelBooking(
        bookingId: widget.docId,
        cancelReason: '訂單保留逾期自動取消',
        cancelBy: 'system',
      );
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.docId)
          .update(<String, dynamic>{'depositExpired': true});
    } finally {
      _autoCancelling = false;
    }
  }

  void _scheduleDepositExpireCheck(
    Map<String, dynamic> data, {
    bool isDaycare = false,
  }) {
    _expireTimer?.cancel();
    if (isDaycare) {
      return;
    }
    if (!_needDepositPayment(data)) {
      return;
    }
    final DateTime? expireAt = SafeParse.parseDate(data['depositExpireAt']);
    if (expireAt == null) {
      return;
    }
    _expireTimer?.cancel();
    final Duration diff = expireAt.difference(DateTime.now());
    if (diff.isNegative) {
      return;
    }
    _expireTimer = Timer(diff, () {
      if (!mounted) {
        return;
      }
      _autoCancelExpiredBooking(data);
    });
  }
}

class CustomerCareSections extends StatefulWidget {
  const CustomerCareSections({
    super.key,
    this.reports,
    this.initialSection = 0,
    required this.medication,
    required this.addons,
  });
  final Widget? reports;
  final Widget medication, addons;
  final int initialSection;

  @override
  State<CustomerCareSections> createState() => _CustomerCareSectionsState();
}

class _CustomerCareSectionsState extends State<CustomerCareSections> {
  late int _selected = widget.initialSection.clamp(
    0,
    widget.reports == null ? 1 : 2,
  );

  @override
  Widget build(BuildContext context) {
    final labels = [if (widget.reports != null) '照護回報', '用藥安排', '加購內容'];
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: TextButton(
                      onPressed: () => setState(() => _selected = i),
                      style: TextButton.styleFrom(
                        foregroundColor: _selected == i
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                        backgroundColor: _selected == i
                            ? colors.primaryContainer
                            : Colors.transparent,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(labels[i], textAlign: TextAlign.center),
                    ),
                  ),
                ),
            ],
          ),
        ),
        [
          if (widget.reports != null) widget.reports!,
          widget.medication,
          widget.addons,
        ][_selected],
      ],
    );
  }
}
