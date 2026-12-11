import '../../medication/medication_widgets.dart';
import '../widgets/admin_booking_schedule.dart';
import 'package:petnest_saas/core/models/pet_snapshot.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_order_workspace.dart';
// 檔案名稱：lib/features/admin/pages/admin_daycare_detail_page.dart
// 功能說明：安親訂單詳情與操作

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_form_answers_section.dart';
import 'package:petnest_saas/features/admin/models/settlement_next_action.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_settlement_panel.dart';
import 'package:petnest_saas/features/admin/widgets/settlement_next_action_view.dart';
import 'package:petnest_saas/features/admin/widgets/admin_internal_handover_card.dart';
import 'package:petnest_saas/core/debug/chat_error_probe.dart';
import 'package:petnest_saas/core/services/booking_inventory_function_service.dart';
import 'package:petnest_saas/core/services/booking_payment_labels.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/daycare_assign_room_rules.dart';
import 'package:petnest_saas/core/services/daycare_function_service.dart';
import 'package:petnest_saas/core/services/daycare_payment_display.dart';
import 'package:petnest_saas/core/services/daycare_pricing_service.dart';
import 'package:petnest_saas/core/services/daycare_status_labels.dart';
import 'package:petnest_saas/core/services/daycare_time_helper.dart';
import 'package:petnest_saas/core/services/pet_shop_form_answers.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_form_summary_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_action_log_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_customer_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_action_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_layout.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_payment_aside.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_policy_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_header_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_shop_identity_debug_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_note_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_pet_strip.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_price_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_status_chip.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_timeline.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_message_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_daycare_assign_room_dialog.dart';
import 'package:petnest_saas/features/admin/widgets/admin_daycare_settle_sheet.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_points_card.dart';

class AdminDaycareDetailPage extends StatelessWidget {
  const AdminDaycareDetailPage({
    super.key,
    required this.shopId,
    required this.bookingId,
    this.canEdit = true,
    this.initialSection = 0,
    this.onClose,
    this.paneToggle,
  });

  final String shopId;
  final String bookingId;
  final bool canEdit;
  final int initialSection;
  final VoidCallback? onClose;
  final Widget? paneToggle;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .snapshots(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
          ) {
            if (!snapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final Map<String, dynamic>? data = snapshot.data!.data();
            if (data == null) {
              return const Scaffold(body: Center(child: Text('找不到訂單')));
            }
            return _DaycareDetailBody(
              shopId: shopId,
              bookingId: bookingId,
              data: data,
              canEdit: canEdit,
              initialSection: initialSection,
              onClose: onClose,
              paneToggle: paneToggle,
            );
          },
    );
  }
}

class _DaycareDetailBody extends StatefulWidget {
  const _DaycareDetailBody({
    required this.shopId,
    required this.bookingId,
    required this.data,
    this.canEdit = true,
    this.initialSection = 0,
    this.onClose,
    this.paneToggle,
  });

  final String shopId;
  final String bookingId;
  final Map<String, dynamic> data;
  final bool canEdit;
  final int initialSection;
  final VoidCallback? onClose;
  final Widget? paneToggle;

  @override
  State<_DaycareDetailBody> createState() => _DaycareDetailBodyState();
}

class _DaycareDetailBodyState extends State<_DaycareDetailBody> {
  bool _busy = false;

  Future<void> _confirmDepositFromProof() async {
    final Map<String, dynamic>
    result = await DaycareFunctionService.instance.manage(
      shopId: widget.shopId,
      bookingId: widget.bookingId,
      // Legacy action name; supports both deposit and full initial payment.
      action: 'confirmDeposit',
      requestId:
          '${widget.bookingId}_confirmDeposit_${DateTime.now().millisecondsSinceEpoch}',
    );
    final bool written =
        result['depositPaid'] == true ||
        (result['depositStatus'] ?? '').toString() == 'confirmed' ||
        (result['paymentStatus'] ?? '').toString() == 'paid';
    if (!written) {
      throw const DaycareFunctionException('確認付款未寫入付款狀態，請重試');
    }
  }

  Future<void> _run(
    String action, {
    Map<String, dynamic> extra = const <String, dynamic>{},
    String confirm = '',
  }) async {
    if (confirm.isNotEmpty) {
      final bool? ok = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          final InitialPaymentChoice choice =
              BookingPaymentStatus.initialPaymentChoice(widget.data);
          final bool paymentConfirm = action == 'confirmDeposit';
          return AlertDialog(
            title: Text(paymentConfirm ? choice.confirmButtonLabel : '確認操作'),
            content: Text(confirm),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(paymentConfirm ? choice.confirmButtonLabel : '確定'),
              ),
            ],
          );
        },
      );
      if (ok != true || !mounted) {
        return;
      }
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => const AlertDialog(
        content: Row(
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('處理中…')),
          ],
        ),
      ),
    );
    setState(() => _busy = true);
    try {
      if (action == 'confirmDeposit') {
        final bool full = BookingPaymentStatus.initialPaymentChoice(
          widget.data,
        ).isFull;
        await _confirmDepositFromProof();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(full ? '全額已確認' : '訂金已確認')));
        }
      } else {
        await DaycareFunctionService.instance.manage(
          shopId: widget.shopId,
          bookingId: widget.bookingId,
          action: action,
          requestId:
              '${widget.bookingId}_${action}_${DateTime.now().millisecondsSinceEpoch}',
          extra: extra,
        );
      }
      if (action == 'cancel') {
        try {
          await BookingInventoryFunctionService.instance.returnBookingInventory(
            shopId: widget.shopId,
            bookingId: widget.bookingId,
          );
        } catch (_) {}
      }
    } catch (error, stack) {
      ChatErrorProbe.dump(
        'AdminDaycareDetail $action',
        error,
        stack,
        operation: 'manageDaycareBooking bookings/${widget.bookingId}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(DaycareFunctionException.from(error))),
        );
      }
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _assignRoom() async {
    await showDaycareAssignRoomDialog(
      context: context,
      shopId: widget.shopId,
      bookingId: widget.bookingId,
      booking: widget.data,
    );
  }

  Future<void> _openSettlement() async {
    final AdminDaycareSettleResult? choice = await showAdminDaycareSettleSheet(
      context: context,
      shopId: widget.shopId,
      bookingId: widget.bookingId,
      booking: widget.data,
    );
    if (choice == null) {
      return;
    }
    await _run(
      'settle',
      extra: <String, dynamic>{
        'actualEndAt': DaycareTimeHelper.callableInstant(choice.actualEndAt),
        'manualAdjust': choice.manualAdjust,
        'manualAdjustReason': choice.manualAdjustReason,
        'manualAdjustmentReason': choice.manualAdjustReason,
        'settlementTopUpMethod': choice.topUpMethod,
        'settlementRefundMethod': choice.refundMethod,
        'settlementRefundNote': choice.refundNote,
        'lockIfClear': choice.lockIfClear,
        if (choice.rewardPointsAdjusted) ...<String, dynamic>{
          'rewardPointsAdjusted': true,
          'rewardPointsFinal': choice.rewardPointsFinal,
          'rewardPointsAdjustReason': choice.rewardPointsAdjustReason,
        },
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> data = widget.data;
    final String status = (data['status'] ?? '').toString();
    final DateTime? start = _ts(data['scheduledStartAt']);
    final DateTime? end = _ts(data['scheduledEndAt']);
    final DateTime? actualStart = _ts(data['actualStartAt']);
    final DateTime? actualEnd = _ts(data['actualEndAt']);
    final Map<String, dynamic> emergency = Map<String, dynamic>.from(
      data['emergencyContact'] ?? <String, dynamic>{},
    );
    final List<Map<String, dynamic>> pets =
        AdminBookingFormAnswersSection.petsOf(data);
    final bool settlementLocked = BookingSettlementMath.isSettlementLocked(
      data,
    );
    final bool cancelled = status == 'cancelled';
    final bool locked = cancelled || settlementLocked;
    final bool roomBased = DaycareAssignRoomRules.isRoomBased(data);
    final int durationMinutes = start != null && end != null
        ? end.difference(start).inMinutes
        : DaycarePaymentDisplay.toInt(
            data['daycarePricingSnapshot'] is Map
                ? (data['daycarePricingSnapshot'] as Map)['durationMinutes']
                : 0,
          );
    final DaycareHourlyDisplayInfo hourlyDisplay = DaycarePricingService
        .instance
        .hourlyDisplayFromBooking(data, startAt: start, endAt: end);
    final ButtonStyle daycareTap = FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
    );
    final InitialPaymentChoice initialChoice =
        BookingPaymentStatus.initialPaymentChoice(data);
    Widget? primaryAction() {
      if (!locked && BookingPaymentStatus.needsInitialPaymentConfirm(data)) {
        return FilledButton(
          style: daycareTap,
          onPressed: _busy
              ? null
              : () => _run(
                  'confirmDeposit',
                  confirm: initialChoice
                      .confirmLines(
                        BookingPaymentLabels.method(data['paymentMethod']),
                      )
                      .join('\n'),
                ),
          child: Text(initialChoice.confirmButtonLabel),
        );
      }
      if (!locked &&
          (status == 'pending' || status == 'pending_confirmation') &&
          !BookingPaymentStatus.needsInitialPaymentConfirm(data)) {
        return FilledButton(
          style: daycareTap,
          onPressed: _busy ? null : () => _run('confirm'),
          child: const Text('確認'),
        );
      }
      if (!locked &&
          status == 'confirmed' &&
          (data['assignStatus'] ?? 'unassigned') != 'assigned') {
        return FilledButton.icon(
          style: daycareTap,
          onPressed: _busy ? null : _assignRoom,
          icon: const Icon(Icons.meeting_room),
          label: const Text('分配房間'),
        );
      }
      if (!locked &&
          status == 'confirmed' &&
          (data['assignStatus'] ?? '') == 'assigned') {
        return FilledButton(
          style: daycareTap,
          onPressed: _busy ? null : () => _run('start'),
          child: const Text('入住'),
        );
      }
      if (!settlementLocked && status == 'checked_in') {
        return FilledButton(
          style: daycareTap,
          onPressed: _busy ? null : _openSettlement,
          child: const Text('結算安親／退房'),
        );
      }
      return null;
    }

    Widget? companionAction({bool iconOnly = false}) {
      if (!locked &&
          (data['assignStatus'] ?? '') == 'assigned' &&
          (status == 'confirmed' || status == 'checked_in')) {
        if (iconOnly) {
          return IconButton(
            tooltip: '換房',
            onPressed: _busy ? null : _assignRoom,
            icon: const Icon(Icons.swap_horiz),
          );
        }
        return OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44)),
          onPressed: _busy ? null : _assignRoom,
          icon: const Icon(Icons.swap_horiz),
          label: const Text('換房'),
        );
      }
      return null;
    }

    Widget? dangerAction() {
      if (!cancelled && !settlementLocked && status != 'completed') {
        return OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 44),
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red),
          ),
          onPressed: _busy ? null : () => _run('cancel', confirm: '確定取消此安親訂單？'),
          child: const Text('取消訂單'),
        );
      }
      return null;
    }

    final SettlementNextAction daycareNext = resolveSettlementNextAction(data);
    final bool wideAside =
        MediaQuery.sizeOf(context).width >=
        AdminBookingDetailMetrics.twoColumnMin;
    final bool hideDaycareCheckout =
        wideAside &&
        daycareNext.kind == SettlementNextActionKind.checkoutOrSettle;
    Widget daycareNextView({required bool bar}) {
      return SettlementNextActionView(
        key: bar ? null : SettlementNextActionView.slotKey,
        action: daycareNext,
        shopId: widget.shopId,
        bookingId: widget.bookingId,
        data: data,
        bar: bar,
        onCheckout: _openSettlement,
        onAdjust:
            settlementLocked ||
                !BookingSettlementMath.isSettlementConfirmed(data)
            ? null
            : _openSettlement,
      );
    }

    final Widget? daycarePrimary = primaryAction();
    final Widget? daycareCompanion = companionAction();
    final Widget? daycareDanger = dangerAction();
    final Widget daycareSticky = Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool iconOnly = constraints.maxWidth < 420;
              final Widget? companion = iconOnly
                  ? companionAction(iconOnly: true)
                  : daycareCompanion;
              return Row(
                children: <Widget>[
                  ?companion,
                  if (companion != null && daycarePrimary != null)
                    const SizedBox(width: 8),
                  if (daycarePrimary != null) Expanded(child: daycarePrimary),
                ],
              );
            },
          ),
        ),
      ),
    );

    return ShopFrontendThemeScope(
      applyMaterial: false,
      shopId: widget.shopId,
      builder: (BuildContext context) {
        AdminShopIdentityLog.logOnce(
          bookingId: widget.bookingId,
          shopId: widget.shopId,
          bookingShopId: (data['shopId'] ?? widget.shopId).toString(),
          settlementLocked: settlementLocked,
        );
        final Widget? wrapPrimary = hideDaycareCheckout
            ? null
            : primaryAction();
        final Widget? wrapCompanion = companionAction();
        final Widget? wrapDanger = dangerAction();
        final bool daycareSettlementSticky =
            widget.canEdit &&
            daycareNext.visible &&
            !(daycareNext.kind == SettlementNextActionKind.checkoutOrSettle &&
                status == 'checked_in');
        final bool collectInitialPayment =
            !locked && BookingPaymentStatus.needsInitialPaymentConfirm(data);
        final bool hasDaycareSticky =
            daycarePrimary != null || daycareCompanion != null;
        return AdminBookingDetailScaffold(
          title: '訂單詳細',
          onClose: widget.onClose,
          paneToggle: widget.paneToggle,
          splitPhoneActions: true,
          bookingCode: (data['bookingCode'] ?? '').toString(),
          banners: const <Widget>[],
          handover: AdminInternalHandoverCard(
            shopId: widget.shopId,
            bookingId: widget.bookingId,
            readOnly: !widget.canEdit || settlementLocked,
          ),
          overview: AdminBookingHeaderCard(
            dense: true,
            data: data,
            bookingId: widget.bookingId,
          ),
          actions:
              widget.canEdit &&
                  (wrapPrimary != null ||
                      wrapCompanion != null ||
                      wrapDanger != null)
              ? AdminBookingDetailCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (BookingPaymentStatus.needsInitialPaymentConfirm(data))
                        SizedBox(
                          width: double.infinity,
                          child: ManualPaymentConfirmSummary(data: data),
                        ),
                      ?wrapPrimary,
                      ?wrapCompanion,
                      ?wrapDanger,
                    ],
                  ),
                )
              : null,
          phoneInlineActions:
              widget.canEdit &&
                  (daycareDanger != null ||
                      BookingPaymentStatus.needsInitialPaymentConfirm(data))
              ? AdminBookingDetailCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (BookingPaymentStatus.needsInitialPaymentConfirm(data))
                        SizedBox(
                          width: double.infinity,
                          child: ManualPaymentConfirmSummary(data: data),
                        ),
                      if (collectInitialPayment) ...[
                        ?daycarePrimary,
                        ?daycareCompanion,
                      ],
                      ?daycareDanger,
                    ],
                  ),
                )
              : null,
          phoneStickyActions: daycareSettlementSticky
              ? daycareNextView(bar: true)
              : (widget.canEdit && hasDaycareSticky && !collectInitialPayment
                    ? daycareSticky
                    : null),
          left: const <Widget>[],
          workspace: AdminBookingWorkspaceContent(
            initialSection: widget.initialSection,
            alerts: [if (pets.any(PetSnapshot.hasDiseaseAlert)) '寵物健康注意事項'],
            preferenceScope:
                '${widget.shopId}:${FirebaseAuth.instance.currentUser?.uid ?? 'local'}',
            balance: AdminBookingWorkspaceBalance(data: data),
            pets: AdminBookingPetStrip(
              pets: pets,
              shopId: widget.shopId,
              userId: PetShopFormAnswers.bookingUserId(data),
            ),
            contacts: AdminBookingCustomerSection(
              compact: true,
              data: data,
              emergency: emergency,
              shopId: widget.shopId,
            ),
            schedule: AdminBookingScheduleData(
              shopId: widget.shopId,
              bookingId: widget.bookingId,
              booking: data,
              canEdit: widget.canEdit,
            ),
            medicationDetails: BookingMedicationPanel(
              bookingId: widget.bookingId,
              booking: data,
              staff: true,
              canManage: widget.canEdit,
            ),
            charges: <Widget>[
              AdminBookingDetailSection(
                title: '服務與費用明細',
                child: AdminBookingPriceSection(
                  data: data,
                  pets: pets,
                  lineItemsOnly: true,
                  bookingId: widget.bookingId,
                ),
              ),
              AdminBookingDetailSection(
                title: '點數',
                showHeading: false,
                child: AdminBookingPointsCard(
                  shopId: widget.shopId,
                  bookingId: widget.bookingId,
                  booking: data,
                  lookupMember: true,
                ),
              ),
            ],
            details: <Widget>[
              AdminBookingDetailSection(
                title: '顧客資訊',
                child: AdminBookingCustomerSection(
                  data: data,
                  emergency: emergency,
                  shopId: widget.shopId,
                ),
              ),
              AdminBookingDetailSection(
                title: '安親時間',
                child: AdminBookingDetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '安親日期：${data['serviceDate'] ?? (start == null ? '未填' : DaycareTimeHelper.formatDate(start))}',
                      ),
                      Text(
                        '預約送達：${DaycareTimeHelper.formatDateTimeOrUnrecorded(start)}',
                      ),
                      Text(
                        '預約接回：${DaycareTimeHelper.formatDateTimeOrUnrecorded(end)}',
                      ),
                      Text(
                        '預計時數：${DaycareTimeHelper.durationLabel(durationMinutes)}',
                      ),
                      const SizedBox(height: 8),
                      Text(hourlyDisplay.reservationText),
                      Text(hourlyDisplay.thisChargeText),
                      Text(
                        '實際送達：${DaycareTimeHelper.formatDateTimeOrUnrecorded(actualStart)}',
                      ),
                      Text(
                        '實際接回／結算完成：${DaycareTimeHelper.formatDateTimeOrUnrecorded(actualEnd)}',
                      ),
                    ],
                  ),
                ),
              ),
              AdminBookingDetailSection(
                title: '安親方案與房間安排',
                child: AdminBookingDetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(hourlyDisplay.billingModeLabel),
                      if (hourlyDisplay.startRuleText.isNotEmpty)
                        Text(hourlyDisplay.startRuleText),
                      if (hourlyDisplay.extraRuleText.isNotEmpty)
                        Text(hourlyDisplay.extraRuleText),
                      if (hourlyDisplay.capText.isNotEmpty)
                        Text(hourlyDisplay.capText),
                      if (hourlyDisplay.ruleText.isNotEmpty)
                        Text(hourlyDisplay.ruleText),
                      if (!roomBased)
                        Text(
                          '安親方案：${data['daycarePlanSnapshot'] is Map ? ((data['daycarePlanSnapshot']['name'] ?? '').toString().trim().isEmpty ? '未填' : data['daycarePlanSnapshot']['name']) : '未填'}',
                        ),
                      if (roomBased)
                        Text(
                          '客戶選擇房型：${(data['requestedRoomTypeName'] ?? '').toString().trim().isEmpty ? '未填' : data['requestedRoomTypeName']}',
                        )
                      else
                        Text(
                          '分配房型：${(data['roomTypeName'] ?? '').toString().trim().isEmpty ? '尚未選擇' : data['roomTypeName']}',
                        ),
                      Text(
                        '實際房間：${(data['roomName'] ?? '').toString().trim().isEmpty ? '尚未分房' : data['roomName']}',
                      ),
                      Text('分房狀態：${DaycareStatusLabels.assignLabel(data)}'),
                      if ((data['convertedBookingId'] ?? '')
                          .toString()
                          .isNotEmpty)
                        Text('已轉住宿：${data['convertedBookingId']}'),
                    ],
                  ),
                ),
              ),
              AdminBookingWorkspaceOrigin(data: data),
              AdminBookingDetailPolicyCard(data: data),
            ],
            activity: <Widget>[
              AdminBookingDetailSection(
                title: '操作紀錄',
                collapsible: true,
                initiallyExpanded: false,
                child: AdminBookingActionLogSection(
                  shopId: widget.shopId,
                  bookingId: widget.bookingId,
                ),
              ),
            ],
          ),
          progress: AdminBookingDetailSection(
            title: '訂單進度',
            collapsible: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AdminBookingStatusChip(
                  status: status,
                  daycare: true,
                  data: data,
                ),
                const SizedBox(height: 10),
                AdminBookingTimeline(
                  data: data,
                  status: status,
                  depositRequired: data['depositRequired'] == true,
                  daycare: true,
                ),
                if (status == 'cancelled') ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    '取消原因：${(data['cancelReason'] ?? '').toString().trim().isEmpty ? '未填' : data['cancelReason']}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '取消來源：${(data['cancelBy'] ?? '').toString().trim().isEmpty ? '未填' : data['cancelBy']}',
                  ),
                ],
              ],
            ),
          ),
          forms: <Widget>[
            AdminBookingFormAnswersSection(
              shopId: widget.shopId,
              bookingId: widget.bookingId,
              data: data,
            ),
          ],
          formSummary: AdminBookingFormSummaryCard(
            shopId: widget.shopId,
            bookingId: widget.bookingId,
            data: data,
          ),
          communication: <Widget>[
            AdminBookingDetailSection(
              title: '客戶備註',
              collapsible: true,
              initiallyExpanded: false,
              child: AdminBookingNoteSection(
                data: data,
                shopId: widget.shopId,
                bookingId: widget.bookingId,
              ),
            ),
            AdminBookingDetailSection(
              title: '訂單留言',
              collapsible: true,
              initiallyExpanded: false,
              child: BookingDetailMessageSection(
                bookingId: widget.bookingId,
                senderType: 'shop',
                bookingStatus: status,
              ),
            ),
          ],
          right: <Widget>[
            if (daycareNext.visible) daycareNextView(bar: false),
            AdminBookingSettlementPanel(
              shopId: widget.shopId,
              bookingId: widget.bookingId,
              data: data,
              onReadjust:
                  settlementLocked ||
                      !BookingSettlementMath.isSettlementConfirmed(data)
                  ? null
                  : _openSettlement,
            ),
            AdminBookingDetailPaymentAside(
              data: data,
              bookingId: widget.bookingId,
              onConfirmDeposit:
                  widget.canEdit &&
                      !locked &&
                      BookingPaymentStatus.needsInitialPaymentConfirm(data)
                  ? () => _run(
                      'confirmDeposit',
                      confirm: BookingPaymentStatus.initialPaymentChoice(data)
                          .confirmLines(
                            BookingPaymentLabels.method(data['paymentMethod']),
                          )
                          .join('\n'),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }

  DateTime? _ts(dynamic raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    return null;
  }
}
