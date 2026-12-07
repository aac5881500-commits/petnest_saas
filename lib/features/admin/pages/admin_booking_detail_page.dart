import '../widgets/admin_payment_correction_dialog.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/core/models/stay_booking_preparation.dart';
import '../widgets/stay_booking_preparation_dialogs.dart';
import '../widgets/admin_initial_payment_confirm_dialog.dart';
import '../widgets/admin_booking_communication_summary.dart';
import '../widgets/admin_booking_schedule.dart';
import 'package:petnest_saas/core/models/pet_snapshot.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_order_workspace.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
// 檔案名稱：lib/features/admin/pages/admin_booking_detail_page.dart
// 功能說明：訂單詳細頁（後台版）
//  店主自己的後台店家詳細頁
//
// 功能：
// - 即時讀取 booking（Firestore）
// - 顯示完整訂單資料
// - 可操作狀態（確認 / 完成 / 取消）
// - 未來可擴充員工操作

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_form_answers_section.dart';
import 'package:petnest_saas/features/admin/models/settlement_next_action.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_settlement_panel.dart';
import 'package:petnest_saas/features/admin/widgets/settlement_next_action_view.dart';
import 'package:petnest_saas/core/services/booking_payment_labels.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/debug/chat_error_probe.dart';
import 'package:petnest_saas/core/services/admin_manual_deposit_confirm.dart';
import 'package:petnest_saas/core/services/booking_settlement_function_service.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/daycare_function_service.dart';
import 'package:petnest_saas/core/services/internal_handover_note_service.dart';
import 'package:petnest_saas/core/exceptions/inventory_exception.dart';
import 'package:petnest_saas/core/services/member_coupon_service.dart';
import 'package:petnest_saas/core/services/booking_service.dart';
import 'package:petnest_saas/core/services/stay_booking_function_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_action_log_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_action_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_customer_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_layout.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_payment_aside.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_detail_policy_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_dialogs.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_extra_charge_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_header_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_shop_identity_debug_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_pet_strip.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_price_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_status_chip.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_text_helpers.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_timeline.dart';
import 'package:petnest_saas/core/services/pet_shop_form_answers.dart';
import 'package:petnest_saas/core/models/daily_care_report_mode.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_form_summary_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_stay_meta_section.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_points_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_stay_settle_sheet.dart';

class AdminBookingDetailPage extends StatelessWidget {
  const AdminBookingDetailPage({
    super.key,
    required this.bookingId,
    this.canEdit = true,
    this.initialSection = 0,
    this.onClose,
    this.paneToggle,
  });

  final String bookingId;
  final int initialSection;
  final VoidCallback? onClose;
  final Widget? paneToggle;

  /// 是否可操作訂單
  /// true：訂單管理進來，可確認 / 取消 / 入住 / 退房
  /// false：房務或會員詳細進來，只能查看
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final doc = snapshot.data!;
        if (!doc.exists) {
          return const Scaffold(body: Center(child: Text('訂單不存在')));
        }

        final data = doc.data() as Map<String, dynamic>;

        final List<Map<String, dynamic>> pets =
            AdminBookingFormAnswersSection.petsOf(data);

        final status = data['status'] ?? 'pending';

        final emergency = Map<String, dynamic>.from(
          data['emergencyContact'] ?? {},
        );

        final depositAmount = data['depositAmount'] ?? 0;
        final depositRequired = data['depositRequired'] == true;
        final String shopId = (data['shopId'] ?? '').toString();
        final String bookingCode = (data['bookingCode'] ?? '')
            .toString()
            .trim();

        return ShopFrontendThemeScope(
          shopId: shopId,
          builder: (BuildContext context) {
            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: InternalHandoverNoteService.instance.stream(
                shopId: shopId,
                bookingId: bookingId,
              ),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>>
                    handoverSnap,
                  ) {
                    final bool handoverHasContent =
                        ((handoverSnap.data?.data()?['text'] ?? '')
                                .toString()
                                .trim())
                            .isNotEmpty;
                    AdminShopIdentityLog.logOnce(
                      bookingId: bookingId,
                      shopId: shopId,
                      bookingShopId: shopId,
                      settlementLocked:
                          BookingSettlementMath.isSettlementLocked(data),
                    );
                    final bool showStayOps =
                        canEdit &&
                        !BookingSettlementMath.isSettlementLocked(data);
                    final String stayStatus = status.toString();
                    final num stayDeposit = depositAmount is num
                        ? depositAmount
                        : 0;
                    final bool stayDepositPaid =
                        BookingPaymentStatus.isDepositConfirmed(data);
                    final StayBookingActionFlags stayFlags =
                        stayBookingActionFlags(
                          data: data,
                          status: stayStatus,
                          depositAmount: stayDeposit,
                          depositPaid: stayDepositPaid,
                        );
                    final SettlementNextAction stayNext =
                        resolveSettlementNextAction(data);
                    final bool stayCanAdjust =
                        canEdit &&
                        !BookingSettlementMath.isSettlementLocked(data) &&
                        BookingSettlementMath.isSettlementConfirmed(data);
                    Widget stayNextView({required bool bar}) {
                      return SettlementNextActionView(
                        key: bar ? null : SettlementNextActionView.slotKey,
                        action: stayNext,
                        shopId: shopId,
                        bookingId: bookingId,
                        data: data,
                        bar: bar,
                        onCheckout: () =>
                            _handleCheckOut(context: context, data: data),
                        onAdjust: stayCanAdjust
                            ? () =>
                                  _handleCheckOut(context: context, data: data)
                            : null,
                      );
                    }

                    final bool staySettlementSticky =
                        stayNext.visible &&
                        !(stayNext.kind ==
                                SettlementNextActionKind.checkoutOrSettle &&
                            stayStatus == 'checked_in') &&
                        (showStayOps || stayNext.done);
                    Widget staySection(AdminBookingActionChrome chrome) {
                      return AdminBookingActionSection(
                        key: chrome == AdminBookingActionChrome.finance
                            ? AdminBookingOrderWorkspaceState
                                  .cancellationFinanceSlot
                            : null,
                        data: data,
                        status: stayStatus,
                        depositAmount: stayDeposit,
                        depositPaid: stayDepositPaid,
                        chrome: chrome,
                        compact: true,
                        onAssignRoom: () async {
                          await showAdminAssignRoomDialog(
                            context: context,
                            bookingId: bookingId,
                            data: data,
                          );
                        },
                        onChangeRoom: () async {
                          await showAdminChangeRoomDialog(
                            context: context,
                            bookingId: bookingId,
                            data: data,
                          );
                        },
                        onConfirmBooking: () async {
                          await _updateStatus('confirmed');
                          if (context.mounted) {
                            await _remindToAssignRoom(context, '訂單已確認');
                          }
                        },
                        onConfirmDeposit: () async {
                          await _confirmDepositAndBooking(context, data);
                        },
                        onCancelBooking: () async {
                          await showAdminCancelBookingDialog(
                            context: context,
                            bookingId: bookingId,
                            checkedIn: stayStatus == 'checked_in',
                          );
                        },
                        onCheckIn: () async {
                          if (data['assignStatus'] != 'assigned' ||
                              data['roomId'] == null ||
                              data['roomName'] == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('此訂單尚未分房，不能辦理入住')),
                            );
                            return;
                          }
                          try {
                            final current =
                                (await FirebaseFirestore.instance
                                        .collection('bookings')
                                        .doc(bookingId)
                                        .get())
                                    .data() ??
                                data;
                            if (!context.mounted) return;
                            if (StayBookingPreparation.needsMedicationReview(
                              current,
                            )) {
                              await remindStayMedicationReview(
                                context: context,
                                booking: current,
                                onReview: () => openMedicationArrangement(
                                  context,
                                  bookingId: bookingId,
                                  booking: current,
                                ),
                              );
                              return;
                            }
                            await BookingService.instance.checkInBooking(
                              bookingId: bookingId,
                            );
                            await FirebaseFirestore.instance
                                .collection('action_logs')
                                .add({
                                  'type': 'booking_status_update',
                                  'bookingId': bookingId,
                                  'bookingShortId': bookingId.substring(0, 8),
                                  'shopId': data['shopId'],
                                  'roomId': data['roomId'],
                                  'roomName': data['roomName'],
                                  'roomTypeName': data['roomTypeName'],
                                  'fromStatus': status,
                                  'toStatus': 'checked_in',
                                  'operatorUid':
                                      FirebaseAuth.instance.currentUser?.uid,
                                  'operatorRole': 'staff',
                                  'operatorEmail':
                                      FirebaseAuth.instance.currentUser?.email,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                          } catch (error) {
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  InventoryException.userMessage(error),
                                ),
                              ),
                            );
                          }
                        },
                        onCheckOut: () async {
                          await _handleCheckOut(context: context, data: data);
                        },
                      );
                    }

                    final Future<void> Function()? onConfirmInitialPayment =
                        canEdit &&
                            !BookingSettlementMath.isSettlementLocked(data) &&
                            BookingPaymentStatus.needsInitialPaymentConfirm(
                              data,
                            )
                        ? () => _confirmDepositAndBooking(context, data)
                        : null;

                    final hasMedicationShortcut =
                        StayBookingPreparation.needsMedicationReview(data) ||
                        (data['medication'] is Map &&
                            (data['medication'] as Map)['state'] ==
                                'confirmed');
                    final hasPaymentProof =
                        BookingPaymentProof.hasPendingReview(data);

                    return AdminBookingDetailScaffold(
                      title: '訂單詳細',
                      bookingCode: bookingCode.isEmpty
                          ? (bookingId.length >= 8
                                ? bookingId.substring(0, 8)
                                : bookingId)
                          : bookingCode,
                      onClose: onClose,
                      paneToggle: paneToggle,
                      splitPhoneActions: true,
                      banners: <Widget>[
                        if (data['source'] == 'admin' &&
                            (data['note'] ?? '').toString().trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AdminBookingDetailCard(
                              child: Text(
                                '代客建立備註：${data['note']}',
                                style: const TextStyle(height: 1.4),
                              ),
                            ),
                          ),
                      ],
                      overview: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AdminBookingHeaderCard(
                            dense: true,
                            data: data,
                            bookingId: bookingId,
                          ),
                          if (hasMedicationShortcut ||
                              hasPaymentProof ||
                              (showStayOps && stayFlags.cancel))
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (hasMedicationShortcut)
                                    _medicationShortcut(context, data),
                                  if (hasPaymentProof)
                                    BookingPaymentProofButton(
                                      data: data,
                                      summary: true,
                                      onConfirmDeposit: onConfirmInitialPayment,
                                    ),
                                  if (showStayOps && stayFlags.cancel)
                                    Builder(
                                      builder: (shortcutContext) =>
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Theme.of(
                                                shortcutContext,
                                              ).colorScheme.error,
                                            ),
                                            onPressed: () => shortcutContext
                                                .findAncestorStateOfType<
                                                  AdminBookingOrderWorkspaceState
                                                >()
                                                ?.showCancellation(
                                                  checkedIn:
                                                      stayStatus ==
                                                      'checked_in',
                                                ),
                                            child: const Text('取消訂單'),
                                          ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      actions: showStayOps
                          ? AdminBookingDetailCard(
                              child: staySection(AdminBookingActionChrome.full),
                            )
                          : null,
                      phoneInlineActions: showStayOps && stayFlags.hasInline
                          ? staySection(AdminBookingActionChrome.phoneInline)
                          : null,
                      desktopStickyActions: showStayOps && stayNext.visible
                          ? stayNextView(bar: true)
                          : null,
                      phoneStickyActions: staySettlementSticky
                          ? stayNextView(bar: true)
                          : (showStayOps && stayFlags.hasSticky
                                ? staySection(
                                    AdminBookingActionChrome.phoneSticky,
                                  )
                                : null),
                      left: const <Widget>[],
                      workspace: AdminBookingWorkspaceContent(
                        communicationSummary: AdminBookingCommunicationSummary(
                          shopId: shopId,
                          bookingId: bookingId,
                          booking: data,
                          readOnly:
                              !canEdit ||
                              BookingSettlementMath.isSettlementLocked(data),
                        ),
                        initialSection: initialSection,
                        alerts: [
                          if (pets.any(PetSnapshot.hasDiseaseAlert)) '寵物健康注意事項',
                        ],
                        preferenceScope:
                            '$shopId:${FirebaseAuth.instance.currentUser?.uid ?? 'local'}',
                        balance: AdminBookingWorkspaceBalance(data: data),
                        pets: AdminBookingPetStrip(
                          pets: pets,
                          shopId: shopId,
                          userId: PetShopFormAnswers.bookingUserId(data),
                        ),
                        contacts: AdminBookingCustomerSection(
                          compact: true,
                          data: data,
                          emergency: emergency,
                          shopId: shopId,
                        ),
                        schedule: AdminBookingScheduleData(
                          shopId: shopId,
                          bookingId: bookingId,
                          booking: data,
                          canEdit: canEdit,
                        ),
                        medicationDetailsBuilder: (onViewOrderConfirmation) =>
                            BookingMedicationPanel(
                              onViewOrderConfirmation: onViewOrderConfirmation,
                              bookingId: bookingId,
                              booking: data,
                              staff: true,
                              canManage: canEdit,
                            ),
                        charges: <Widget>[
                          AdminBookingDetailSection(
                            title: '點數',
                            showHeading: false,
                            child: AdminBookingPointsCard(
                              shopId: shopId,
                              bookingId: bookingId,
                              booking: data,
                              lookupMember: true,
                            ),
                          ),
                          if (!BookingSettlementMath.isSettlementConfirmed(
                            data,
                          ))
                            AdminBookingDetailSection(
                              title: '服務與費用明細',
                              child: AdminBookingPriceSection(
                                data: data,
                                pets: pets,
                                lineItemsOnly: true,
                                bookingId: bookingId,
                              ),
                            ),
                          if (!BookingSettlementMath.isSettlementConfirmed(
                                data,
                              ) &&
                              data['extraCharges'] is List &&
                              (data['extraCharges'] as List).isNotEmpty)
                            AdminBookingDetailSection(
                              title: '退房額外費用',
                              collapsible: true,
                              initiallyExpanded: false,
                              child: AdminBookingExtraChargeSection(data: data),
                            ),
                        ],
                        details: <Widget>[
                          AdminBookingDetailSection(
                            title: '顧客資訊',
                            child: AdminBookingCustomerSection(
                              data: data,
                              emergency: emergency,
                              shopId: shopId,
                            ),
                          ),
                          AdminBookingDetailSection(
                            title: '入住／退房日期',
                            child: AdminBookingStayMetaSection(data: data),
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
                              shopId: shopId,
                              bookingId: bookingId,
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
                            AdminBookingStatusChip(status: status.toString()),
                            const SizedBox(height: 10),
                            AdminBookingTimeline(
                              data: data,
                              status: status,
                              depositRequired: depositRequired,
                            ),
                            if (status == 'cancelled') ...<Widget>[
                              const SizedBox(height: 10),
                              Text(
                                '取消原因：${data['cancelReason'] ?? '未填寫'}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '取消來源：${adminBookingCancelByText(data['cancelBy'])}',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      forms: <Widget>[
                        if (data['source'] == 'admin')
                          AdminBookingFormAnswersSection(
                            shopId: shopId,
                            bookingId: bookingId,
                            data: data,
                          ),
                      ],
                      formSummary: data['source'] == 'admin'
                          ? AdminBookingFormSummaryCard(
                              shopId: shopId,
                              bookingId: bookingId,
                              data: data,
                            )
                          : null,
                      communication: <Widget>[_buildMemberAdminNote(data)],
                      right: <Widget>[
                        if (stayNext.visible) stayNextView(bar: false),
                        if (showStayOps &&
                            stayStatus == 'checked_in' &&
                            stayFlags.cancel)
                          staySection(AdminBookingActionChrome.finance),
                        AdminBookingSettlementPanel(
                          paymentEvidence: AdminBookingDetailPaymentAside(
                            data: data,
                            bookingId: bookingId,
                            onConfirmDeposit: onConfirmInitialPayment,
                            evidenceOnly: true,
                          ),
                          onViewMedication: () =>
                              _openMedicationDetails(context, data),
                          shopId: shopId,
                          bookingId: bookingId,
                          data: data,
                          onReadjust:
                              canEdit &&
                                  !BookingSettlementMath.isSettlementLocked(
                                    data,
                                  )
                              ? () {
                                  _handleCheckOut(context: context, data: data);
                                }
                              : null,
                        ),
                        if (!BookingSettlementMath.isSettlementConfirmed(data))
                          AdminBookingDetailPaymentAside(
                            data: data,
                            bookingId: bookingId,
                            onConfirmDeposit: onConfirmInitialPayment,
                          ),
                      ],
                      handoverHasContent: handoverHasContent,
                    );
                  },
            );
          },
        );
      },
    );
  }

  Widget _buildMemberAdminNote(Map<String, dynamic> bookingData) {
    final shopId = (bookingData['shopId'] ?? '').toString();
    final userId = (bookingData['userId'] ?? '').toString();

    if (shopId.isEmpty || userId.isEmpty) {
      return const SizedBox();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final note = (data['adminNote1'] ?? '').toString().trim();

        if (note.isEmpty) {
          return const SizedBox();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12, bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.orange.shade100),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.note_alt_outlined, color: Colors.orange.shade800),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '店家會員備註：$note',
                  style: TextStyle(
                    color: Colors.orange.shade900,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleCheckOut({
    required BuildContext context,
    required Map<String, dynamic> data,
  }) async {
    final String shopId = (data['shopId'] ?? '').toString().trim();
    final AdminStaySettleResult? result = await showAdminStaySettleSheet(
      context: context,
      shopId: shopId,
      bookingId: bookingId,
      booking: data,
    );
    if (result == null) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    List<String> evidenceImageUrls = <String>[];
    if (result.images.isNotEmpty) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('照片上傳中，請稍候...'),
            ],
          ),
        ),
      );
      try {
        evidenceImageUrls = await _uploadExtraChargeImages(
          bookingId: bookingId,
          images: result.images,
        );
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('照片上傳失敗：$e')));
        }
        return;
      }
      if (context.mounted) {
        Navigator.pop(context);
      }
    }

    final bool alreadyEnded =
        data['checkOutAt'] != null ||
        data['checkedOutAt'] != null ||
        (data['status'] ?? '').toString() == 'checked_out' ||
        data['stayRoomReleased'] == true;
    try {
      await BookingSettlementFunctionService.instance.call(
        shopId: shopId,
        bookingId: bookingId,
        action: 'checkOutStay',
        requestId: alreadyEnded
            ? 'checkOutStay_adjust_${DateTime.now().millisecondsSinceEpoch}'
            : 'checkOutStay_$bookingId',
        extra: <String, dynamic>{
          'manualAdjust': result.manualAdjust,
          'reason': result.manualAdjustReason,
          'settlementTopUpMethod': result.topUpMethod,
          'settlementRefundMethod': result.refundMethod,
          'settlementRefundNote': result.refundNote,
          'lockIfClear': result.lockIfClear,
          'evidenceImageUrls': evidenceImageUrls,
          if (result.rewardPointsAdjusted) ...<String, dynamic>{
            'rewardPointsAdjusted': true,
            'rewardPointsFinal': result.rewardPointsFinal,
            'rewardPointsAdjustReason': result.rewardPointsAdjustReason,
          },
        },
      );
    } on DaycareFunctionException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }

    try {
      final String checkoutShopId = (data['shopId'] ?? '').toString().trim();
      if (checkoutShopId.isNotEmpty) {
        final DocumentSnapshot<Map<String, dynamic>> updatedBookingSnapshot =
            await FirebaseFirestore.instance
                .collection('bookings')
                .doc(bookingId)
                .get();
        final Map<String, dynamic> updatedBookingData =
            updatedBookingSnapshot.data() ?? <String, dynamic>{};
        final bool daycare =
            (updatedBookingData['bookingKind'] ?? '').toString() == 'daycare' ||
            (updatedBookingData['serviceType'] ?? '').toString() == 'daycare';
        final dynamic rawServiceEnd = daycare
            ? updatedBookingData['actualEndAt'] ??
                  updatedBookingData['checkedOutAt'] ??
                  updatedBookingData['completedAt']
            : updatedBookingData['checkOutAt'] ??
                  updatedBookingData['checkedOutAt'] ??
                  updatedBookingData['completedAt'];
        DateTime? serviceEnd;
        if (rawServiceEnd is Timestamp) {
          serviceEnd = rawServiceEnd.toDate();
        } else if (rawServiceEnd is DateTime) {
          serviceEnd = rawServiceEnd;
        } else if (rawServiceEnd is String) {
          serviceEnd = DateTime.tryParse(rawServiceEnd);
        }
        if (serviceEnd != null) {
          final DateTime expiresAt = serviceEnd.add(
            const Duration(hours: DailyCareReportMode.retentionHours),
          );
          final QuerySnapshot<Map<String, dynamic>> downloadSnapshot =
              await FirebaseFirestore.instance
                  .collection('daily_care_photo_downloads')
                  .where('bookingId', isEqualTo: bookingId)
                  .get();
          if (downloadSnapshot.docs.isNotEmpty) {
            final WriteBatch batch = FirebaseFirestore.instance.batch();
            for (final doc in downloadSnapshot.docs) {
              batch.update(doc.reference, <String, dynamic>{
                'expiresAt': Timestamp.fromDate(expiresAt),
              });
            }
            await batch.commit();
          }
        }
      }
    } catch (error, stackTrace) {
      debugPrint('退房完成，但更新照護照片下載期限失敗：$error');
      debugPrintStack(stackTrace: stackTrace);
    }

    final String userId = (data['userId'] ?? '').toString().trim();
    final String couponId = (data['couponId'] ?? '').toString().trim();
    if (couponId.isNotEmpty) {
      try {
        await MemberCouponService.instance.redeemCoupon(
          shopId: shopId,
          couponId: couponId,
          userId: userId,
          bookingId: bookingId,
        );
      } catch (error, stackTrace) {
        debugPrint('優惠券核銷失敗：$error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
    try {
      await StayBookingFunctionService.instance.manage(
        shopId: shopId,
        bookingId: bookingId,
        action: 'release',
      );
    } catch (error, stackTrace) {
      debugPrint('退房釋放房型保留失敗：$error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<List<String>> _uploadExtraChargeImages({
    required String bookingId,
    required List<XFile> images,
  }) async {
    final List<String> urls = [];

    for (final image in images) {
      final bytes = await image.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('圖片太大，請選擇 5MB 以下的圖片');
      }

      final ref = FirebaseStorage.instance
          .ref()
          .child('booking_extra_charges')
          .child(bookingId)
          .child('${DateTime.now().millisecondsSinceEpoch}_${image.name}');

      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));

      final url = await ref.getDownloadURL();
      urls.add(url);
    }

    return urls;
  }

  Future<void> _updateStatus(String newStatus) async {
    final user = FirebaseAuth.instance.currentUser;

    final doc = await FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .get();

    final data = doc.data() ?? {};
    final oldStatus = data['status'] ?? '';

    await BookingService.instance.updateBookingStatus(
      bookingId: bookingId,
      status: newStatus,
    );

    await FirebaseFirestore.instance.collection('action_logs').add({
      'type': 'booking_status_update',

      /// 訂單資訊
      'bookingId': bookingId,
      'bookingShortId': bookingId.substring(0, 8),
      'shopId': data['shopId'],
      'roomId': data['roomId'],
      'roomName': data['roomName'],
      'roomTypeName': data['roomTypeName'],

      /// 狀態變化
      'fromStatus': oldStatus,
      'toStatus': newStatus,

      /// 操作者
      'operatorUid': user?.uid,
      'operatorRole': 'staff',
      'operatorEmail': user?.email,

      /// 時間
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Widget _medicationShortcut(
    BuildContext context,
    Map<String, dynamic> booking,
  ) {
    final medication = booking['medication'];
    final state = medication is Map ? medication['state'] : null;
    final canReview =
        canEdit &&
        StayBookingPreparation.needsMedicationReview(booking) &&
        state != 'pending_customer' &&
        booking['status'] == 'confirmed' &&
        !BookingSettlementMath.isSettlementLocked(booking);
    return OutlinedButton.icon(
      icon: const Icon(Icons.medication_outlined),
      label: Text(
        canReview
            ? '核對用藥'
            : state == 'pending_customer'
            ? '待飼主確認 · 查看用藥'
            : '查看用藥安排',
      ),
      onPressed: () =>
          _openMedicationDetails(context, booking, canReview: canReview),
    );
  }

  Future<void> _openMedicationDetails(
    BuildContext context,
    Map<String, dynamic> booking, {
    bool canReview = false,
  }) async {
    if (canReview) {
      await openMedicationArrangement(
        context,
        bookingId: bookingId,
        booking: booking,
      );
      return;
    }
    final stream = FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .snapshots();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SizedBox(
          width: 860,
          height: (MediaQuery.sizeOf(dialogContext).height * .88).clamp(
            360.0,
            780.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '用藥安排',
                        style: Theme.of(dialogContext).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: '關閉',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: stream,
                  builder: (context, snapshot) {
                    final current = snapshot.data?.data() ?? booking;
                    final medication = current['medication'];
                    final tabbed =
                        medication is Map &&
                        (medication['state'] == 'confirmed' ||
                            medication['finalized'] == true);
                    final panel = BookingMedicationPanel(
                      bookingId: bookingId,
                      booking: current,
                      staff: true,
                      canManage: false,
                      tabbedDetails: tabbed,
                    );
                    return tabbed
                        ? panel
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(12),
                            child: panel,
                          );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _remindToAssignRoom(
    BuildContext context,
    String successMessage,
  ) async {
    Map<String, dynamic>? current;
    try {
      current =
          (await FirebaseFirestore.instance
                  .collection('bookings')
                  .doc(bookingId)
                  .get())
              .data();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$successMessage，請至訂單操作確認房間安排。')),
        );
      }
      return;
    }
    if (!context.mounted || current == null) return;
    await remindStayRoomAssignment(
      context: context,
      booking: current,
      successMessage: successMessage,
      onAssignRoom: () => showAdminAssignRoomDialog(
        context: context,
        bookingId: bookingId,
        data: current!,
      ),
    );
  }

  /// UI 小工具
  Future<void> _applyConfirmDeposit() {
    return AdminManualDepositConfirm.confirmStayBooking(bookingId: bookingId);
  }

  Future<void> _confirmDepositAndBooking(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final InitialPaymentChoice choice =
        BookingPaymentStatus.initialPaymentChoice(data);
    final String methodLabel = BookingPaymentLabels.method(
      data['paymentMethod'],
    );
    final bool? ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AdminInitialPaymentConfirmDialog(
          choice: choice,
          methodLabel: methodLabel,
          onRequestCorrection: data['depositStatus'] == 'pending_review'
              ? () async {
                  final proofs = BookingPaymentProof.records(data)
                      .where(
                        (p) =>
                            !p.legacy &&
                            (p.purpose == 'deposit' || p.purpose == 'full'),
                      )
                      .toList();
                  final done = await showDialog<bool>(
                    context: dialogContext,
                    barrierDismissible: false,
                    builder: (_) => AdminPaymentCorrectionDialog(
                      bookingId: bookingId,
                      expectedProofId: proofs.isEmpty || proofs.last.legacy
                          ? ''
                          : proofs.last.proofId,
                    ),
                  );
                  return done == true;
                }
              : null,
        );
      },
    );
    if (ok != true || !context.mounted) {
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          content: Row(
            children: <Widget>[
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(child: Text('正在${choice.confirmButtonLabel}…')),
            ],
          ),
        );
      },
    );
    var paymentConfirmed = false;
    try {
      await _applyConfirmDeposit();
      paymentConfirmed = true;
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(choice.isFull ? '全額已確認' : '訂金已確認')),
        );
      }
    } catch (error, stack) {
      ChatErrorProbe.dump(
        'AdminBookingDetail confirmDeposit',
        error,
        stack,
        operation: 'bookings/$bookingId confirmStayBooking',
      );
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(ChatErrorProbe.describe(error))));
      }
    }
    if (paymentConfirmed && context.mounted) {
      await _remindToAssignRoom(context, choice.isFull ? '全額已確認入帳' : '訂金已確認入帳');
    }
  }
}
