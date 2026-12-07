import 'booking_detail_explanations.dart';
import 'package:petnest_saas/core/models/pet_snapshot.dart';
// 檔案名稱：lib/features/booking/widgets/booking_detail/booking_detail_view_data.dart
// 功能說明：客戶端訂單詳細頁顯示資料：只做讀取與文案，不寫入 Firestore、不重算計價。

import 'package:petnest_saas/core/models/booking_kind.dart';
import 'package:petnest_saas/core/models/daily_care_entitlement.dart';
import 'package:petnest_saas/core/models/daily_care_report_mode.dart';
import 'package:petnest_saas/core/models/booking_order_form_answers.dart';
import 'package:petnest_saas/core/models/daycare_settings_model.dart';
import 'package:petnest_saas/core/models/payment_gateway_status.dart';
import 'package:petnest_saas/core/services/booking_form_visibility.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/daycare_pricing_service.dart';
import 'package:petnest_saas/core/services/daycare_time_helper.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/services/settlement_adjust_display.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_parse.dart';

enum BookingDetailTermsState { confirmed, unconfirmed, needsReconfirm }

class BookingDetailFeeLine {
  const BookingDetailFeeLine({
    required this.label,
    required this.amount,
    this.subtitle = '',
    this.isDiscount = false,
    this.isTotal = false,
    this.isReference = false,
  });

  final String label;
  final int amount;
  final String subtitle;
  final bool isDiscount;
  final bool isTotal;
  final bool isReference;
}

class BookingDetailTimelineItem {
  const BookingDetailTimelineItem({
    required this.title,
    this.time,
    this.active = false,
  });

  final String title;
  final DateTime? time;
  final bool active;
}

class BookingDetailPetInfo {
  const BookingDetailPetInfo({
    required this.name,
    required this.photoUrl,
    required this.careSummary,
    this.staffHidden = true,
  });

  final String name;
  final String photoUrl;
  final String careSummary;
  final bool staffHidden;
}

class BookingDetailViewData {
  BookingDetailViewData._({required this.raw, required this.docId});

  final Map<String, dynamic> raw;
  final String docId;

  factory BookingDetailViewData.fromBooking({
    required Map<String, dynamic>? data,
    required String docId,
  }) {
    return BookingDetailViewData._(
      raw: BookingDetailParse.parseMap(data),
      docId: docId.trim(),
    );
  }

  String get shopId => BookingDetailParse.parseString(raw['shopId']);

  String get shopName => BookingDetailParse.parseString(raw['shopName']);

  int get petCount {
    if (pets.isNotEmpty) {
      return pets.length;
    }
    return BookingDetailParse.parseList(raw['petIds']).length;
  }

  String get kind => BookingKind.resolve(raw);

  bool get isDaycare => kind == BookingKind.daycare;

  String get serviceLabel => BookingKind.label(kind);

  String get pageTitle => isDaycare ? '安親詳細' : '住宿詳細';

  String get bookingCode {
    final String code = BookingDetailParse.parseString(raw['bookingCode']);
    if (code.isNotEmpty) {
      return code;
    }
    if (docId.length <= 8) {
      return docId;
    }
    return docId.substring(0, 8);
  }

  String get status => BookingDetailParse.parseString(raw['status']);

  String get depositStatus {
    if (isSettlementTopUp) {
      final String status = BookingDetailParse.parseString(
        raw['settlementTopUpStatus'],
      );
      if (status == 'pending_review') {
        return 'pending_review';
      }
    }
    return BookingDetailParse.parseString(raw['depositStatus']);
  }

  String get paymentMethod {
    if (isSettlementTopUp) {
      final String top = BookingDetailParse.parseString(
        raw['settlementTopUpMethod'],
      );
      if (top.isNotEmpty) {
        return top;
      }
    }
    return BookingDetailParse.parseString(raw['paymentMethod']);
  }

  bool get isSettlementTopUp =>
      BookingSettlementMath.isSettlementConfirmed(raw) &&
      remainingAmount > 0 &&
      !BookingSettlementMath.isSettlementLocked(raw) &&
      BookingDetailParse.parseString(raw['userId']).isNotEmpty;

  String get payAmountType => BookingPaymentStatus.resolvePayAmountType(raw);

  String get assignStatus =>
      BookingDetailParse.parseString(raw['assignStatus']);

  String get pricingMode {
    final String rawMode = BookingDetailParse.parseString(raw['pricingMode']);
    if (rawMode.isNotEmpty) {
      return DaycarePricingModes.normalize(rawMode);
    }
    if (isDaycare &&
        BookingDetailParse.parseString(raw['requestedRoomTypeId']).isNotEmpty) {
      return DaycarePricingModes.roomType;
    }
    return DaycarePricingModes.independentPlan;
  }

  bool get isIndependentDaycare =>
      isDaycare && !DaycarePricingModes.isRoomBased(pricingMode);

  bool get isRoomTypeDaycare =>
      isDaycare && DaycarePricingModes.isRoomBased(pricingMode);

  DateTime? get startDate =>
      BookingDetailParse.parseDate(raw['startDate']) ??
      BookingDetailParse.parseDate(raw['scheduledStartAt']);

  DateTime? get endDate =>
      BookingDetailParse.parseDate(raw['endDate']) ??
      BookingDetailParse.parseDate(raw['scheduledEndAt']);

  DateTime? get scheduledStartAt =>
      BookingDetailParse.parseDate(raw['scheduledStartAt']) ?? startDate;

  DateTime? get scheduledEndAt =>
      BookingDetailParse.parseDate(raw['scheduledEndAt']) ?? endDate;

  DateTime? get actualStartAt =>
      BookingDetailParse.parseDate(raw['actualStartAt']);

  DateTime? get actualEndAt => BookingDetailParse.parseDate(raw['actualEndAt']);

  DateTime? get checkOutAt => BookingDetailParse.parseDate(raw['checkOutAt']);

  DateTime? get createdAt => BookingDetailParse.parseDate(raw['createdAt']);

  DateTime? get confirmedAt =>
      BookingDetailParse.parseDate(raw['confirmedAt']) ??
      BookingDetailParse.parseDate(raw['depositPaidAt']);

  DateTime? get checkInAt => BookingDetailParse.parseDate(raw['checkInAt']);

  DateTime? get cancelledAt => BookingDetailParse.parseDate(raw['cancelledAt']);

  DateTime? get depositSubmittedAt =>
      BookingDetailParse.parseDate(raw['depositSubmittedAt']);

  DateTime? get paidAt => BookingDetailParse.parseDate(raw['paidAt']);

  int get nights {
    final int stored = BookingDetailParse.parseMoney(raw['nights']);
    if (stored > 0) {
      return stored;
    }
    if (startDate == null || endDate == null) {
      return 0;
    }
    final int diff = DateTime(endDate!.year, endDate!.month, endDate!.day)
        .difference(DateTime(startDate!.year, startDate!.month, startDate!.day))
        .inDays;
    return diff < 0 ? 0 : diff;
  }

  int get daycareDays {
    if (startDate == null || endDate == null) {
      return 1;
    }
    final DateTime start = DateTime(
      startDate!.year,
      startDate!.month,
      startDate!.day,
    );
    final DateTime end = DateTime(endDate!.year, endDate!.month, endDate!.day);
    final int diff = end.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  String get durationLabel {
    if (isDaycare) {
      if (isIndependentDaycare) {
        final int minutes = BookingDetailParse.parseMoney(
          raw['actualMinutes'] != null && raw['actualMinutes'] != 0
              ? raw['actualMinutes']
              : (raw['quotedMinutes'] ?? raw['includedMinutes']),
        );
        if (minutes > 0) {
          final int hours = minutes ~/ 60;
          final int rest = minutes % 60;
          if (hours > 0 && rest > 0) {
            return '$hours 小時 $rest 分';
          }
          if (hours > 0) {
            return '$hours 小時';
          }
          return '$minutes 分鐘';
        }
      }
      return '$daycareDays 天';
    }
    return '${nights <= 0 ? 1 : nights} 晚';
  }

  String get dateRangeLabel {
    if (startDate == null) {
      return '';
    }
    final String start = _dateText(startDate!);
    if (endDate == null || _sameDay(startDate!, endDate!)) {
      return start;
    }
    return '$start － ${_dateText(endDate!)}';
  }

  List<Map<String, dynamic>> get pets =>
      BookingDetailParse.parseMapList(raw['pets']);

  dynamic get customerSubmitFormRaw =>
      raw['customFormAnswers'] ??
      raw['bookingFormAnswers'] ??
      raw['formAnswers'];

  Map<String, dynamic> get customerPetFormAnswers =>
      BookingOrderFormAnswers.resolveByPetId(booking: raw, admin: false);

  bool get showCustomerSubmitFormOnCustomerPage {
    final dynamic rawAnswers = customerSubmitFormRaw;
    final bool hasAnswers = rawAnswers is Map
        ? rawAnswers.isNotEmpty
        : rawAnswers is List && rawAnswers.isNotEmpty;
    return BookingFormVisibility.showCustomerSubmitForm(
      data: raw,
      hasAnswers:
          hasAnswers ||
          BookingOrderFormAnswers.filledCountOfMap(customerPetFormAnswers) > 0,
    );
  }

  bool get showAdminCreateFormOnCustomerPage =>
      BookingFormVisibility.showAdminCreateForm(
        data: raw,
        isShopView: false,
        hasAnswers: true,
      );

  String get petNames {
    final List<String> names = pets
        .map(
          (Map<String, dynamic> pet) =>
              BookingDetailParse.parseString(pet['name']),
        )
        .where((String name) => name.isNotEmpty)
        .toList();
    if (names.isEmpty) {
      return '';
    }
    return names.join('、');
  }

  String get roomTypeName {
    if (isIndependentDaycare && !_roomAssigned) {
      return '';
    }
    final String requested = BookingDetailParse.parseString(
      raw['requestedRoomTypeName'],
    );
    final String assigned = BookingDetailParse.parseString(
      raw['roomTypeNameSnapshot'] ?? raw['roomTypeName'],
    );
    if (isRoomTypeDaycare) {
      return assigned.isNotEmpty ? assigned : requested;
    }
    return assigned.isNotEmpty ? assigned : requested;
  }

  String get roomName {
    final String name = BookingDetailParse.parseString(
      raw['roomName'] ?? raw['roomNumber'] ?? raw['roomNumberSnapshot'],
    );
    if (name == '---' || name == '-' || name == '—') {
      return '';
    }
    return name;
  }

  bool get _roomAssigned {
    final String roomId = BookingDetailParse.parseString(raw['roomId']);
    return roomId.isNotEmpty ||
        roomName.isNotEmpty ||
        assignStatus == 'assigned';
  }

  String get roomAssignmentLabel {
    if (_roomAssigned) {
      final String type = roomTypeName;
      final String number = roomName;
      if (type.isNotEmpty && number.isNotEmpty) {
        return '$type ・ $number';
      }
      if (number.isNotEmpty) {
        return number;
      }
      if (type.isNotEmpty) {
        return type;
      }
    }
    if (isIndependentDaycare) {
      return '店家確認後安排房型與房間';
    }
    if (isRoomTypeDaycare) {
      final String requested = BookingDetailParse.parseString(
        raw['requestedRoomTypeName'],
      );
      if (requested.isNotEmpty) {
        return '$requested ・ 店家確認後安排房間';
      }
      return '店家確認後安排房間';
    }
    if (roomTypeName.isNotEmpty) {
      return '$roomTypeName ・ 店家確認後安排房間';
    }
    return '店家確認後安排房間';
  }

  bool get showsPlaceholderDash =>
      roomAssignmentLabel.contains('---') || roomName == '---';

  String get statusTitle {
    if (status == 'cancelled') {
      return '已取消';
    }
    if (isDaycare && BookingSettlementMath.isOrderComplete(raw)) {
      return '已完成';
    }
    if (BookingSettlementMath.isAwaitingClear(raw)) {
      if (BookingSettlementMath.refundDue(data: raw) > 0) {
        return '待退款處理';
      }
      return '待支付結算尾款';
    }
    if (status == 'completed') {
      return '已完成';
    }
    if (status == 'checked_out') {
      return '已退房／待結清';
    }
    if (status == 'checked_in') {
      return isDaycare ? '安親中' : '入住中';
    }
    if (isDaycare &&
        BookingPaymentStatus.isDepositConfirmed(raw) &&
        (status == 'pending' ||
            status == 'pending_confirmation' ||
            status == 'confirmed')) {
      return '訂金已確認';
    }
    if (status == 'confirmed') {
      if (_isUpcoming) {
        return isDaycare ? '即將安親' : '即將入住';
      }
      return '店家已確認';
    }
    if (depositStatus == 'needs_correction') return '請重新回傳付款資料';
    if (depositStatus == 'pending_review') {
      return '付款資料審核中';
    }
    if (_needsPaymentAction) {
      return '等待付款';
    }
    return '等待店家確認';
  }

  bool get _isUpcoming {
    if (startDate == null) {
      return false;
    }
    final DateTime now = DateTime.now();
    final DateTime startDay = DateTime(
      startDate!.year,
      startDate!.month,
      startDate!.day,
    );
    final DateTime today = DateTime(now.year, now.month, now.day);
    return !startDay.isAfter(today.add(const Duration(days: 2))) &&
        !startDay.isBefore(today);
  }

  bool get _needsPaymentAction {
    const pendingStatuses = {'pending', 'pending_confirmation', 'unpaid'};
    if (!pendingStatuses.contains(status)) return false;
    if (isDaycare && !BookingPaymentStatus.requiresUpfrontPayment(raw)) {
      return false;
    }
    return BookingPaymentStatus.needsInitialPaymentConfirm(raw);
  }

  String get nextStepHint {
    if (status == 'cancelled') {
      return '此訂單已取消。';
    }
    if (BookingSettlementMath.isAwaitingClear(raw)) {
      final int remain = BookingSettlementMath.remainingDue(data: raw);
      final int refund = BookingSettlementMath.refundDue(data: raw);
      if (remain > 0) {
        return '服務已結束，待支付結算尾款 NT\$$remain。';
      }
      if (refund > 0) {
        return '服務已結束，等待店家退款 NT\$$refund。';
      }
    }
    if (status == 'completed' || BookingSettlementMath.isOrderComplete(raw)) {
      if (BookingSettlementMath.balanceDelta(data: raw) > 0) {
        return '尚有待補款，請完成付款。';
      }
      return isDaycare ? '本次安親已完成，感謝您的預約。' : '本次住宿已完成，感謝您的預約。';
    }
    if (status == 'checked_in') {
      return isDaycare ? '安親進行中，可查看每日照護與房間服務。' : '住宿進行中，可查看每日照護與房間服務。';
    }
    if (depositStatus == 'pending_review') {
      return '付款資料已送出，店家確認後會更新付款狀態。';
    }
    if (isDaycare && BookingPaymentStatus.isDepositConfirmed(raw)) {
      if (payAmountType == 'full') {
        return '已付全額 NT\$$paidAmount／尚餘 NT\$$remainingAmount';
      }
      return BookingPaymentStatus.depositPaidSummary(raw);
    }
    if (status == 'confirmed') {
      return isDaycare ? '預約已確認，請於送達前完成相關資料。' : '房間已保留，請於入住前完成相關資料。';
    }
    if (statusTitle == '等待付款') {
      final payment = BookingPaymentStatus.initialPaymentChoice(raw);
      return '請前往「費用與付款」查看${payment.dueLabel} NT\$${payment.amount} 與付款方式。';
    }
    if (!isDaycare && BookingPaymentStatus.isDepositConfirmed(raw)) {
      return '訂金已入帳，店家確認預約後會通知您。';
    }
    return '預約已送出，店家確認後會通知您。';
  }

  int get totalAmount {
    final int payable = BookingDetailParse.parseMoney(
      raw['totalPayableAmount'],
    );
    if (payable > 0) {
      return payable;
    }
    final int total = BookingDetailParse.parseMoney(raw['totalPrice']);
    if (total > 0) {
      return total;
    }
    if (isIndependentDaycare || isRoomTypeDaycare) {
      final int estimate = BookingDetailParse.parseMoney(
        raw['estimateTotalPrice'] ?? raw['quotedTotalPrice'],
      );
      if (estimate > 0) {
        return estimate;
      }
    }
    return BookingDetailParse.parseMoney(
      raw['totalAmount'] ?? raw['total'] ?? 0,
    );
  }

  int get paidAmount => BookingPaymentStatus.resolvePaid(raw);

  int get remainingAmount {
    final int remain = BookingSettlementMath.balanceDelta(data: raw);
    return remain < 0 ? 0 : remain;
  }

  int get dueNowAmount {
    final int topUp = BookingSettlementMath.balanceDelta(data: raw);
    if (topUp > 0 &&
        (status == 'completed' ||
            status == 'checked_in' ||
            status == 'checked_out' ||
            BookingPaymentStatus.isDepositConfirmed(raw))) {
      return topUp;
    }
    return BookingPaymentStatus.resolveDueNow(raw);
  }

  int get depositAmount => BookingPaymentStatus.resolveDepositAmount(raw);

  bool get hasEarlyCheckout =>
      raw['earlyCheckoutPreparedAt'] != null ||
      ((raw['medication'] as Map?)?['tasks'] as List? ?? [])
          .whereType<Map>()
          .any((task) => task['earlyCheckout'] == true);
  DateTime? get actualCheckoutTime =>
      checkOutAt ?? BookingDetailParse.parseDate(raw['checkedOutAt']);
  String get earlyCheckoutLabel =>
      actualCheckoutTime != null ||
          ['checked_out', 'completed'].contains(status)
      ? '已提早退房'
      : '提早退房處理中';

  bool get showDepositDue {
    if (BookingSettlementMath.isSettlementConfirmed(raw) ||
        (depositAmount > 0 && paidAmount >= depositAmount)) {
      return false;
    }
    if (payAmountType == 'full') {
      return false;
    }
    return depositAmount > 0 && !BookingPaymentStatus.isDepositConfirmed(raw);
  }

  bool get canChangePaymentChoice =>
      BookingPaymentStatus.canChangePaymentChoice(raw);

  bool get isPaidInFull {
    if (isDaycare || BookingSettlementMath.isSettlementConfirmed(raw)) {
      return BookingSettlementMath.isOrderComplete(raw);
    }
    return BookingSettlementMath.remainingDue(data: raw) <= 0 &&
        BookingSettlementMath.refundDue(data: raw) <= 0 &&
        paidAmount > 0 &&
        totalAmount > 0;
  }

  bool get showEstimateLabel {
    if (!isDaycare) {
      return false;
    }
    if (BookingSettlementMath.isSettlementConfirmed(raw) ||
        status == 'completed') {
      return false;
    }
    if (BookingDetailParse.parseBool(raw['priceQuoteLocked'])) {
      return false;
    }
    if (BookingDetailParse.parseDate(raw['priceConfirmedAt']) != null &&
        !isRoomTypeDaycare) {
      return false;
    }
    if (isRoomTypeDaycare &&
        BookingDetailParse.parseMoney(raw['totalPrice']) <= 0) {
      return true;
    }
    return isIndependentDaycare && status != 'completed';
  }

  int get pendingMedicationEstimate =>
      BookingSettlementMath.pendingMedicationEstimate(raw);

  int get displayOrderTotal =>
      BookingSettlementMath.orderDisplayTotal(raw, totalAmount);

  String get totalAmountLabel => pendingMedicationEstimate > 0
      ? '預估總額（含用藥）'
      : showEstimateLabel
      ? '暫估金額'
      : '訂單總額';

  String get daycareBillingRuleText {
    if (!isDaycare) {
      return '';
    }
    return DaycarePricingService.instance.hourlyRuleTextFromBooking(raw);
  }

  String get paymentMethodLabel {
    switch (paymentMethod) {
      case PaymentMethodType.bankTransfer:
      case 'bank_transfer':
      case 'bankTransfer':
      case '銀行轉帳':
        return '銀行轉帳';
      case PaymentMethodType.cash:
        return '到店付款';
      case PaymentMethodType.creditCard:
        return '信用卡';
      case PaymentMethodType.atm:
        return 'ATM 虛擬帳號';
      case PaymentMethodType.convenienceStoreCode:
        return '超商代碼';
      default:
        return paymentMethod.isEmpty ? '未設定' : paymentMethod;
    }
  }

  String get paymentStatusLabel {
    if (status == 'cancelled') {
      return '已取消';
    }
    if (isDaycare) {
      return daycarePaymentStatusLabel;
    }
    if (isPaidInFull) {
      return '已付清';
    }
    if (BookingSettlementMath.isStayAwaitingClear(raw)) {
      if (BookingSettlementMath.refundDue(data: raw) > 0) {
        return '待退款處理';
      }
      return '待支付結算尾款';
    }
    if (depositStatus == 'needs_correction') return '請重新回傳付款資料';
    if (depositStatus == 'pending_review') {
      return '付款資料審核中';
    }
    if (depositStatus == 'confirmed' && remainingAmount > 0) {
      return '尚有尾款';
    }
    if (remainingAmount > 0) {
      return '待付款';
    }
    return '未付款';
  }

  String get daycareDepositProgressLabel {
    if (BookingSettlementMath.isSettlementConfirmed(raw)) return '已併入結算，不另收訂金';
    if (depositAmount > 0 && paidAmount >= depositAmount) {
      return '已收款（含原訂金 NT\$$depositAmount）';
    }
    if (depositAmount <= 0 &&
        !BookingPaymentStatus.requiresUpfrontPayment(raw)) {
      return '不需訂金';
    }
    if (BookingPaymentStatus.isDepositConfirmed(raw)) {
      return '訂金已付 NT\$$depositAmount';
    }
    if (depositAmount > 0) {
      return '待付訂金 NT\$$depositAmount';
    }
    return '不需訂金';
  }

  String get daycareBalanceProgressLabel {
    if (!BookingSettlementMath.isSettlementConfirmed(raw)) {
      return '服務完成後結算尾款';
    }
    final int remain = BookingSettlementMath.remainingDue(data: raw);
    final int refund = BookingSettlementMath.refundDue(data: raw);
    if (remain > 0) {
      return '待支付結算尾款 NT\$$remain';
    }
    if (refund > 0) {
      return '等待店家退款 NT\$$refund';
    }
    final int expected = BookingSettlementMath.expectedTotal(data: raw);
    final int deposit = BookingPaymentStatus.isDepositConfirmed(raw)
        ? depositAmount
        : 0;
    final int balancePaid = expected - deposit;
    if (balancePaid <= 0) {
      return '無結算尾款';
    }
    return '結算尾款已付 NT\$$balancePaid';
  }

  String get daycarePaymentStatusLabel {
    if (BookingSettlementMath.isOrderComplete(raw)) {
      return '已付清';
    }
    if (BookingSettlementMath.isAwaitingClear(raw)) {
      if (BookingSettlementMath.refundDue(data: raw) > 0) {
        return '等待店家退款';
      }
      return '待支付結算尾款';
    }
    if (depositStatus == 'needs_correction') return '請重新回傳付款資料';
    if (depositStatus == 'pending_review') {
      return '付款資料審核中';
    }
    if (payAmountType == 'full' && paidAmount > 0 && remainingAmount <= 0) {
      return '全額已付';
    }
    if (BookingPaymentStatus.isDepositConfirmed(raw)) {
      return '訂金已付';
    }
    if (payAmountType == 'full' && dueNowAmount > 0) {
      return '待付全額';
    }
    if (depositAmount > 0) {
      return '待付訂金';
    }
    return '服務完成後結算尾款';
  }

  bool get isBankTransfer {
    return ShopPaymentMethods.isManualBankTransferPayment(paymentMethod);
  }

  String? get paymentShortcutLabel {
    if (dueNowAmount <= 0 ||
        status == 'cancelled' ||
        BookingSettlementMath.isSettlementLocked(raw))
      return null;
    if (showBankTransferForm) return '查看轉帳帳號';
    if (PaymentMethodType.isOnlinePayment(paymentMethod) &&
        canCreateOnlinePaymentCandidate &&
        depositStatus != 'pending_review') {
      return '繼續付款';
    }
    return null;
  }

  bool get canRevisePaymentProof =>
      isBankTransfer &&
      depositStatus == 'pending_review' &&
      !BookingSettlementMath.isSettlementLocked(raw) &&
      !BookingSettlementMath.isSettlementConfirmed(raw) &&
      raw['settledAt'] == null &&
      ![
        'cancelled',
        'completed',
        'checked_out',
        'expired',
        'rejected',
        'no_show',
      ].contains(status) &&
      !BookingPaymentStatus.initialPaymentChoice(raw).settled;

  bool get showBankTransferForm {
    if (!isBankTransfer) {
      return false;
    }
    if (status == 'cancelled' ||
        BookingSettlementMath.isSettlementLocked(raw)) {
      return false;
    }
    if (isSettlementTopUp) {
      return true;
    }
    if (isDaycare && BookingSettlementMath.isOrderComplete(raw)) {
      return false;
    }
    if (status == 'completed' && !isDaycare) {
      return false;
    }
    if (depositStatus == 'pending_review' || depositStatus == 'confirmed') {
      return false;
    }
    return remainingAmount > 0 ||
        BookingDetailParse.parseMoney(raw['depositAmount']) > 0;
  }

  bool get canCreateOnlinePaymentCandidate {
    if (BookingSettlementMath.isSettlementLocked(raw) ||
        status == 'cancelled') {
      return false;
    }
    if (BookingDetailParse.parseString(raw['userId']).isEmpty) {
      return false;
    }
    return remainingAmount > 0;
  }

  String get transferProofUrl {
    if (isSettlementTopUp) {
      return BookingDetailParse.parseString(
        raw['settlementTopUpTransferImageUrl'],
      );
    }
    return BookingDetailParse.parseString(raw['transferImageUrl']);
  }

  String get customerName =>
      BookingDetailParse.parseString(raw['customerName']);

  String get customerPhone =>
      BookingDetailParse.parseString(raw['customerPhone']);

  String get address => BookingDetailParse.parseString(raw['address']);

  Map<String, dynamic> get emergency =>
      BookingDetailParse.parseMap(raw['emergencyContact']);

  String get emergencyName => BookingDetailParse.parseString(emergency['name']);

  String get emergencyPhone =>
      BookingDetailParse.parseString(emergency['phone']);

  String get emergencyRelation =>
      BookingDetailParse.parseString(emergency['relation']);

  String get customerNote {
    final String note = BookingDetailParse.parseString(raw['note']);
    if (note.isEmpty || note == '無' || note == '沒有' || note == '尚無') {
      return '';
    }
    return note;
  }

  bool get showCustomerNote => customerNote.isNotEmpty;

  String get staffNote => BookingDetailParse.parseString(
    raw['staffNote'] ?? raw['adminNote'] ?? raw['internalNote'],
  );

  bool get isManualOrder {
    final String source = BookingDetailParse.parseString(raw['source']);
    return source == 'admin' || source == 'manual';
  }

  bool get canCancel {
    return !BookingPaymentStatus.cancellationNeedsShopContact(raw) &&
        (status == 'pending' || status == 'unpaid');
  }

  /// 訂金或款項已確認、訂單尚未完成／取消時，改走申請退款溝通流程。
  bool get canRequestRefund {
    if (status == 'cancelled' || status == 'completed' || status == 'no_show') {
      return false;
    }
    return depositStatus == 'confirmed' || paidAmount > 0;
  }

  bool get contactShopInsteadOfCancel =>
      !const [
        'cancelled',
        'completed',
        'no_show',
        'checked_out',
      ].contains(status) &&
      (BookingPaymentStatus.cancellationNeedsShopContact(raw) ||
          const ['confirmed', 'checked_in'].contains(status));

  bool get showCancellationEntry => canCancel || contactShopInsteadOfCancel;

  bool get paidCancelNeedsRefundHint =>
      paidAmount > 0 || depositStatus == 'confirmed';

  String get cancelReason =>
      BookingDetailParse.parseString(raw['cancelReason']);

  bool get couponReturnedKnown {
    return raw.containsKey('couponReturned') ||
        raw.containsKey('couponRefunded');
  }

  bool get couponReturned => BookingDetailParse.parseBool(
    raw['couponReturned'] ?? raw['couponRefunded'],
  );

  bool get pointsReturnedKnown {
    return raw.containsKey('pointsReturned') ||
        raw.containsKey('pointsRefunded');
  }

  bool get pointsReturned => BookingDetailParse.parseBool(
    raw['pointsReturned'] ?? raw['pointsRefunded'],
  );

  int get earnedPoints => BookingDetailParse.parseMoney(
    raw['issuedPoints'] ??
        raw['pointsIssuedAmount'] ??
        raw['rewardPointAmount'] ??
        raw['pointsIssued'] ??
        raw['rewardPoints'] ??
        raw['earnedPoints'],
  );

  int get expectedEarnPoints => BookingDetailParse.parseMoney(
    raw['rewardPointsSystem'] ?? raw['expectedRewardPoints'],
  );

  int get pointsUsedCount => BookingDetailParse.parseMoney(raw['pointsUsed']);

  int get pointsDiscountNtd => BookingDetailParse.parseMoney(
    raw['pointAmount'] ?? raw['pointsDiscountAmount'],
  );

  bool get showExpectedPoints {
    if (status == 'cancelled' || status == 'no_show') {
      return false;
    }
    if (earnedPoints > 0) {
      return false;
    }
    return expectedEarnPoints > 0;
  }

  bool get showEarnedPoints => earnedPoints > 0;

  bool get showReview => isDaycare
      ? BookingSettlementMath.isOrderComplete(raw)
      : status == 'completed';

  bool get reviewed => BookingDetailParse.parseBool(raw['reviewed']);

  String get reviewLabel => isDaycare ? '安親評價' : '住宿評價';

  int get termsVersion => BookingDetailParse.parseMoney(
    raw['termsVersion'] ?? raw['policyVersion'],
  );

  String get termsTitle {
    final String title = BookingDetailParse.parseString(
      raw['termsTitle'] ?? raw['policyTitle'],
    );
    if (title.isNotEmpty) {
      return title;
    }
    return isDaycare ? '安親條款' : '住宿條款';
  }

  String get policySectionTitle => isDaycare ? '安親條款' : '住宿條款';

  DateTime? get termsAcceptedAt =>
      BookingDetailParse.parseDate(raw['termsAcceptedAt']) ??
      BookingDetailParse.parseDate(raw['policyAcceptedAt']);

  BookingDetailTermsState get termsState {
    if (BookingDetailParse.parseBool(raw['termsNeedsReconfirm']) ||
        BookingDetailParse.parseBool(raw['policyNeedsReconfirm'])) {
      return BookingDetailTermsState.needsReconfirm;
    }
    if (termsVersion > 0 ||
        BookingDetailParse.parseBool(raw['policyAccepted'])) {
      return BookingDetailTermsState.confirmed;
    }
    return BookingDetailTermsState.unconfirmed;
  }

  bool get stayArrangementComplete {
    if (isDaycare) {
      return scheduledStartAt != null && scheduledEndAt != null;
    }
    return startDate != null && endDate != null;
  }

  bool get feedingComplete {
    for (final Map<String, dynamic> pet in pets) {
      final List<String> keys = <String>[
        'note',
        'medicalStatus',
        'vaccine',
        'food',
        'medication',
        'diet',
        'feeding',
        'medicine',
        'litterType',
      ];
      for (final String key in keys) {
        if (BookingDetailParse.parseString(pet[key]).isNotEmpty) {
          return true;
        }
      }
    }
    final Map<String, dynamic> answers = BookingDetailParse.parseMap(
      raw['customFormAnswers'] ??
          raw['bookingFormAnswers'] ??
          raw['formAnswers'],
    );
    return answers.isNotEmpty;
  }

  bool get depositRequirementComplete {
    if (isPaidInFull) {
      return true;
    }
    if (BookingPaymentStatus.isDepositConfirmed(raw)) {
      return true;
    }
    if (isDaycare && !BookingPaymentStatus.requiresUpfrontPayment(raw)) {
      return true;
    }
    if (depositAmount <= 0 && payAmountType != 'full') {
      return true;
    }
    return false;
  }

  String get paymentProgressSubtitle {
    if (isPaidInFull) {
      return '已付清';
    }
    if (BookingSettlementMath.isSettlementConfirmed(raw)) {
      if (BookingSettlementMath.remainingDue(data: raw) > 0) {
        return '待支付結算尾款';
      }
      if (BookingSettlementMath.refundDue(data: raw) > 0) {
        return '待退款處理';
      }
    }
    if ((depositAmount <= 0 && payAmountType != 'full') ||
        (isDaycare && !BookingPaymentStatus.requiresUpfrontPayment(raw))) {
      return '不需訂金，服務完成後結算尾款';
    }
    if (BookingPaymentStatus.isDepositConfirmed(raw)) {
      return '訂金已付，結算尾款待服務結束';
    }
    if (depositStatus == 'pending_review') {
      return '付款資料已送出，待店家確認入帳';
    }
    if (dueNowAmount <= 0) return '本次無待付款';
    final label = showDepositDue ? '本次應付訂金' : '本次應付';
    return '$label NT\$ $dueNowAmount';
  }

  bool get stayDataComplete =>
      termsState != BookingDetailTermsState.unconfirmed &&
      termsState != BookingDetailTermsState.needsReconfirm &&
      depositRequirementComplete;

  bool get showCamera {
    return status == 'checked_in' &&
        BookingDetailParse.parseString(raw['roomId']).isNotEmpty &&
        BookingDetailParse.parseString(raw['shopId']).isNotEmpty;
  }

  /// 照片固定保留 24 小時。不讀店家 downloadHoursAfterCheckout，也不用預定結束時間。
  DateTime? dailyCareDownloadDeadline() {
    final DateTime? end = isDaycare
        ? actualEndAt ??
              BookingDetailParse.parseDate(raw['checkedOutAt']) ??
              BookingDetailParse.parseDate(raw['completedAt'])
        : checkOutAt ??
              BookingDetailParse.parseDate(raw['checkedOutAt']) ??
              BookingDetailParse.parseDate(raw['completedAt']);
    if (end == null) {
      return null;
    }
    return end.add(const Duration(hours: DailyCareReportMode.retentionHours));
  }

  /// 文字照護紀錄在服務結束後仍可查看，不受照片下載期限影響。
  bool canViewDailyCareRecord({bool daycareCareEnabled = false}) {
    if (DailyCareEntitlement.explicitlyNoReports(raw)) {
      return false;
    }
    if (isDaycare) {
      if (!daycareCareEnabled || status == 'cancelled') {
        return false;
      }
      return status == 'checked_in' ||
          status == 'completed' ||
          status == 'checked_out';
    }
    return status == 'checked_in' || status == 'completed';
  }

  bool canViewDailyCare({DateTime? now, bool daycareCareEnabled = false}) {
    if (DailyCareEntitlement.explicitlyNoReports(raw)) {
      return false;
    }
    if (isDaycare) {
      if (!daycareCareEnabled || status == 'cancelled') {
        return false;
      }
      if (status == 'checked_in') {
        return true;
      }
      if (status == 'completed' || status == 'checked_out') {
        final DateTime? deadline = dailyCareDownloadDeadline();
        if (deadline == null) {
          return true;
        }
        return (now ?? DateTime.now()).isBefore(deadline);
      }
      return false;
    }
    if (status == 'checked_in') {
      return true;
    }
    if (status != 'completed') {
      return false;
    }
    final DateTime? deadline = dailyCareDownloadDeadline();
    if (deadline == null) {
      return false;
    }
    return (now ?? DateTime.now()).isBefore(deadline);
  }

  bool dailyCareDownloadExpired({DateTime? now}) {
    if (status != 'completed') {
      return false;
    }
    final DateTime? deadline = dailyCareDownloadDeadline();
    if (deadline == null) {
      return false;
    }
    return !(now ?? DateTime.now()).isBefore(deadline);
  }

  int get overtimeMinutes =>
      BookingDetailParse.parseMoney(raw['overtimeMinutes']);

  int get overtimeAmount =>
      BookingDetailParse.parseMoney(raw['overtimeAmount']);

  int get graceMinutes => BookingDetailParse.parseMoney(
    raw['overtimeGraceMinutes'] ?? raw['graceMinutes'],
  );

  List<Map<String, dynamic>> get extraCharges =>
      BookingDetailParse.parseMapList(raw['extraCharges']);

  bool get hasExtraCharges => extraCharges.isNotEmpty;

  int get extraChargesTotal {
    int sum = 0;
    for (final Map<String, dynamic> item in extraCharges) {
      sum += BookingDetailParse.parseMoney(item['amount']);
    }
    return sum;
  }

  String _daycareFeeExplanation(BookingSettlementDisplayLine line) {
    if (line.isDiscount && line.label == campaignLabel) {
      return campaignExplanation(raw);
    }
    if (line.label == '退房追加費用') return _extraChargeExplanation;
    if (line.isDiscount || line.isTotal || line.isReference) {
      return line.subtitle;
    }
    for (final addon in BookingDetailParse.parseMapList(raw['addons'])) {
      final amount = BookingDetailParse.parseMoney(
        addon['amount'] ?? addon['total'],
      );
      if (addon['name'] != line.label || line.amount != amount) continue;
      final detail = addonExplanation(addon, pets);
      return [
        line.subtitle,
        detail,
      ].where((text) => text.isNotEmpty).toSet().join(' ・ ');
    }
    return line.subtitle;
  }

  String get _extraChargeExplanation => extraCharges
      .map((item) {
        final label = BookingDetailParse.parseString(
          item['title'] ?? item['name'],
        );
        final amount = BookingDetailParse.parseMoney(item['amount']);
        return '${label.isEmpty ? '追加項目' : label}：NT\$ $amount';
      })
      .join('\n');

  String get campaignLabel {
    final name = BookingDetailParse.parseString(raw['discountCampaignName']);
    return name.isEmpty ? '優惠活動折扣' : name;
  }

  List<BookingDetailFeeLine> get feeLines {
    final List<BookingDetailFeeLine> lines = <BookingDetailFeeLine>[];
    if (!isDaycare && BookingSettlementMath.isSettlementConfirmed(raw)) {
      final base = BookingSettlementMath.quotedTotal(raw);
      final extra = BookingSettlementMath.extraChargeSum(raw);
      final overtime = BookingDetailParse.parseMoney(raw['overtimeAmount']);
      final manual = SettlementAdjustDisplay.amountOf(raw);
      final extras = (raw['extraCharges'] as List? ?? [])
          .whereType<Map>()
          .toList();
      final detailed = extras.fold<int>(
        0,
        (sum, entry) => sum + BookingDetailParse.parseMoney(entry['amount']),
      );
      return [
        BookingDetailFeeLine(label: '原住宿費用', amount: base),
        if (detailed == extra)
          for (final entry in extras)
            BookingDetailFeeLine(
              label: '${entry['title'] ?? entry['name'] ?? '追加費用'}',
              amount: BookingDetailParse.parseMoney(entry['amount']),
              subtitle: '${entry['note'] ?? ''}',
            )
        else if (extra != 0)
          BookingDetailFeeLine(label: '追加費用', amount: extra),
        if (overtime != 0)
          BookingDetailFeeLine(label: '超時費用', amount: overtime),
        if (manual != 0)
          BookingDetailFeeLine(
            label: manual > 0 ? '店家加收' : '店家減收',
            amount: manual.abs(),
            isDiscount: manual < 0,
            subtitle: SettlementAdjustDisplay.reasonOf(raw),
          ),
        BookingDetailFeeLine(
          label: '最終應收',
          amount: BookingSettlementMath.expectedTotal(data: raw),
          isTotal: true,
        ),
      ];
    }

    void addLine({
      required String label,
      required int amount,
      String subtitle = '',
      bool isDiscount = false,
      bool force = false,
    }) {
      if (!force && amount == 0 && subtitle.isEmpty) {
        return;
      }
      if (!force && amount == 0) {
        return;
      }
      lines.add(
        BookingDetailFeeLine(
          label: label,
          amount: amount,
          subtitle: subtitle,
          isDiscount: isDiscount,
        ),
      );
    }

    if (isDaycare) {
      for (final BookingSettlementDisplayLine line
          in BookingFinalSettlementDisplay.daycareLines(raw)) {
        if (!line.isReference &&
            !line.isTotal &&
            line.amount == 0 &&
            line.subtitle.isEmpty) {
          continue;
        }
        lines.add(
          BookingDetailFeeLine(
            label: line.label,
            amount: line.amount,
            subtitle: _daycareFeeExplanation(line),
            isDiscount: line.isDiscount,
            isTotal: line.isTotal,
            isReference: line.isReference,
          ),
        );
      }
      return lines;
    }
    final int room = BookingDetailParse.parseMoney(raw['roomSubtotal']);
    final int base = BookingDetailParse.parseMoney(raw['basePrice']);
    final int nightCount = nights <= 0 ? 1 : nights;
    addLine(
      label: '房費',
      amount: room > 0 ? room : base * nightCount,
      subtitle: base > 0 && (room == 0 || base * nightCount == room)
          ? '每晚 NT\$ $base × $nightCount 晚'
          : '$nightCount 晚住宿，依預約時的房費計算',
    );
    addLine(
      label: '多寵物加價',
      amount: BookingDetailParse.parseMoney(raw['extraPetTotal']) > 0
          ? BookingDetailParse.parseMoney(raw['extraPetTotal'])
          : BookingDetailParse.parseMoney(raw['extraPetPrice']) *
                BookingDetailParse.parseMoney(raw['extraPetCount']) *
                nightCount,
      subtitle: BookingDetailParse.parseMoney(raw['extraPetCount']) > 0
          ? '${BookingDetailParse.parseMoney(raw['extraPetCount'])} 隻加收 × $nightCount 晚'
          : '依預約時的多寵物收費計算',
    );

    for (final Map<String, dynamic> addon in BookingDetailParse.parseMapList(
      raw['addons'],
    )) {
      final String type = BookingDetailParse.parseString(addon['type']);
      final String name = BookingDetailParse.parseString(addon['name']);
      final int count = BookingDetailParse.parseMoney(addon['count'] ?? 1);
      final int total = BookingDetailParse.parseMoney(
        addon['total'] ??
            (BookingDetailParse.parseMoney(addon['price']) * count),
      );
      String group = '加購';
      if (type == 'time' || type == 'time_addon') {
        group = '時間加購';
      } else if (type == 'custom') {
        group = '客製服務';
      } else if (type == 'daily_timed') {
        group = '每日分時段服務';
      } else if (type == 'daily_care') {
        group = '照護加購';
      }
      addLine(
        label: name.isEmpty ? group : name,
        amount: total > 0
            ? total
            : BookingDetailParse.parseMoney(addon['amount']),
        subtitle: addonExplanation(addon, pets),
      );
    }

    if (!isDaycare) {
      addLine(
        label: '特殊日期加價',
        amount: BookingDetailParse.parseMoney(
          raw['specialDateSurchargeAmount'],
        ),
      );
    }
    addLine(
      label: campaignLabel,
      subtitle: campaignExplanation(raw),
      amount: BookingDetailParse.parseMoney(raw['discountAmount']),
      isDiscount: true,
    );
    addLine(
      label: BookingDetailParse.parseString(raw['couponName']).isEmpty
          ? '優惠券折扣'
          : BookingDetailParse.parseString(raw['couponName']),
      subtitle: '下單時使用的優惠券折抵',
      amount: BookingDetailParse.parseMoney(raw['couponDiscountAmount']),
      isDiscount: true,
    );
    addLine(
      label: '點數折抵',
      subtitle: pointsUsedCount > 0 ? '使用 $pointsUsedCount 點' : '依下單時的點數折抵紀錄',
      amount: BookingDetailParse.parseMoney(
        raw['pointAmount'] ?? raw['pointsDiscountAmount'],
      ),
      isDiscount: true,
    );
    if (pendingMedicationEstimate > 0) {
      addLine(
        label: '用藥預估',
        amount: pendingMedicationEstimate,
        subtitle: BookingSettlementMath.advanceMedicationAmount(raw) > 0
            ? '已列入預約應付金額，退房依實際結果調整'
            : '退房時依實際執行結果收費',
      );
    }
    if (hasExtraCharges) {
      addLine(
        label: '退房追加費用',
        amount: extraChargesTotal,
        subtitle: _extraChargeExplanation,
      );
    }
    final int manual = SettlementAdjustDisplay.amountOf(raw);
    if (BookingSettlementMath.isSettlementConfirmed(raw) && manual != 0) {
      addLine(
        label: manual > 0 ? '手動加收' : '手動減免',
        amount: manual.abs(),
        subtitle: SettlementAdjustDisplay.customerNoteOf(raw),
        isDiscount: manual < 0,
        force: true,
      );
    }

    lines.add(
      BookingDetailFeeLine(
        label: BookingSettlementMath.isSettlementConfirmed(raw)
            ? '最終結算應付'
            : (showEstimateLabel || pendingMedicationEstimate > 0
                  ? '預估總額'
                  : '最終總額'),
        amount: BookingSettlementMath.isSettlementConfirmed(raw)
            ? BookingSettlementMath.expectedTotal(data: raw)
            : displayOrderTotal,
        isTotal: true,
      ),
    );
    return lines;
  }

  List<BookingDetailTimelineItem> get timeline {
    final List<BookingDetailTimelineItem> items = <BookingDetailTimelineItem>[
      BookingDetailTimelineItem(title: '已送出預約', time: createdAt, active: true),
    ];
    if (depositSubmittedAt != null || depositStatus == 'pending_review') {
      items.add(
        BookingDetailTimelineItem(
          title: '付款資料已送出',
          time: depositSubmittedAt,
          active: true,
        ),
      );
    }
    if (paidAt != null || depositStatus == 'confirmed' || paidAmount > 0) {
      items.add(
        BookingDetailTimelineItem(
          title: '付款完成',
          time: paidAt ?? BookingDetailParse.parseDate(raw['depositPaidAt']),
          active: paidAmount > 0 || depositStatus == 'confirmed',
        ),
      );
    }
    items.add(
      BookingDetailTimelineItem(
        title: '店家已確認',
        time: confirmedAt,
        active:
            status == 'confirmed' ||
            status == 'checked_in' ||
            status == 'checked_out' ||
            status == 'completed',
      ),
    );
    items.add(
      BookingDetailTimelineItem(
        title: isDaycare ? '安親開始' : '已入住',
        time: checkInAt ?? actualStartAt,
        active:
            status == 'checked_in' ||
            status == 'checked_out' ||
            status == 'completed' ||
            BookingSettlementMath.isSettlementConfirmed(raw),
      ),
    );
    if (isDaycare) {
      items.add(
        BookingDetailTimelineItem(
          title: '接回／結算完成',
          time: checkOutAt ?? actualEndAt,
          active: BookingSettlementMath.isSettlementConfirmed(raw),
        ),
      );
      items.add(
        BookingDetailTimelineItem(
          title: '訂單完成',
          time:
              BookingDetailParse.parseDate(raw['completedAt']) ??
              checkOutAt ??
              actualEndAt,
          active: BookingSettlementMath.isOrderComplete(raw),
        ),
      );
    } else {
      items.add(
        BookingDetailTimelineItem(
          title: '已退房',
          time: checkOutAt ?? actualEndAt,
          active:
              status == 'checked_out' ||
              status == 'completed' ||
              BookingSettlementMath.isSettlementConfirmed(raw),
        ),
      );
      items.add(
        BookingDetailTimelineItem(
          title: '訂單完成',
          time:
              BookingDetailParse.parseDate(raw['completedAt']) ??
              checkOutAt ??
              actualEndAt,
          active: BookingSettlementMath.isOrderComplete(raw),
        ),
      );
    }
    if (status == 'cancelled') {
      items.add(
        BookingDetailTimelineItem(
          title: cancelReason.isEmpty ? '已取消' : '已取消：$cancelReason',
          time: cancelledAt,
          active: true,
        ),
      );
    }
    return items;
  }

  List<BookingDetailPetInfo> get petInfos {
    return pets.map((Map<String, dynamic> pet) {
      final List<String> care = <String>[];
      void take(String key, String label) {
        final String value = BookingDetailParse.parseString(pet[key]);
        if (value.isNotEmpty) {
          care.add('$label：$value');
        }
      }

      take('vaccineTypes', '疫苗類型');
      take('vaccineStatus', '疫苗狀態');
      take('note', '備註');
      take('medicalStatus', '疾病／醫療');
      take('food', '餵食');
      take('diet', '飲食');
      take('medication', '用藥');
      take('medicine', '用藥');
      take('litterType', '貓砂');
      for (final row in PetSnapshot.careRows(pet)) {
        care.add('${row.key}：${row.value}');
      }
      return BookingDetailPetInfo(
        name: BookingDetailParse.parseString(pet['name']),
        photoUrl: BookingDetailParse.parseString(
          pet['photoUrl'] ?? pet['imageUrl'] ?? pet['image'],
        ),
        careSummary: care.join('、'),
      );
    }).toList();
  }

  int get customerUnreadCount =>
      BookingDetailParse.parseMoney(raw['customerUnreadMessageCount']);

  String get lastMessageText =>
      BookingDetailParse.parseString(raw['lastMessageText']);

  DateTime? get lastMessageAt =>
      BookingDetailParse.parseDate(raw['lastMessageAt']);

  String formatDateTime(DateTime? value) {
    if (value == null) {
      return '';
    }
    final String y = value.year.toString().padLeft(4, '0');
    final String m = value.month.toString().padLeft(2, '0');
    final String d = value.day.toString().padLeft(2, '0');
    final String h = value.hour.toString().padLeft(2, '0');
    final String min = value.minute.toString().padLeft(2, '0');
    return '$y/$m/$d $h:$min';
  }

  String formatDaycareDateTime(DateTime? value) {
    return DaycareTimeHelper.formatDateTimeOrUnrecorded(value);
  }

  String formatDate(DateTime? value) {
    if (value == null) {
      return '';
    }
    return _dateText(value);
  }

  static String _dateText(DateTime value) {
    final String y = value.year.toString().padLeft(4, '0');
    final String m = value.month.toString().padLeft(2, '0');
    final String d = value.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  static bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String paymentPurposeLabel(String purpose, {String amountType = ''}) {
    return PaymentPurpose.displayLabel(purpose, amountType: amountType);
  }

  static String paymentRecordStatusLabel(String status) {
    switch (status) {
      case PaymentTransactionStatus.paid:
        return '已付款';
      case PaymentTransactionStatus.awaitingPayment:
      case PaymentTransactionStatus.pending:
      case PaymentTransactionStatus.creating:
        return '待付款';
      case PaymentTransactionStatus.processing:
        return '處理中';
      case PaymentTransactionStatus.failed:
        return '失敗';
      case PaymentTransactionStatus.expired:
        return '已逾期';
      case PaymentTransactionStatus.cancelled:
        return '已取消';
      case PaymentTransactionStatus.superseded:
        return '已失效（結算金額已更新）';
      default:
        return status;
    }
  }
}
