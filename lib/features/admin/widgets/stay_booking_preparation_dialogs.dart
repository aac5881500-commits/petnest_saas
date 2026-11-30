import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/stay_booking_preparation.dart';

Future<void> remindStayRoomAssignment({
  required BuildContext context,
  required Map<String, dynamic> booking,
  required String successMessage,
  required Future<void> Function() onAssignRoom,
}) async {
  if (!StayBookingPreparation.needsRoom(booking)) return;
  final assign = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.meeting_room_outlined),
      title: const Text('接下來請安排房間'),
      content: Text('$successMessage。這筆訂單尚未分房，安排完成後才能辦理入住。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('稍後安排'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('立即分房'),
        ),
      ],
    ),
  );
  if (assign == true && context.mounted) await onAssignRoom();
}

/// A pending request cannot silently become an executable medication schedule.
Future<void> remindStayMedicationReview({
  required BuildContext context,
  required Map<String, dynamic> booking,
  required Future<void> Function() onReview,
}) async {
  final medication = booking['medication'];
  final waitingCustomer =
      medication is Map && medication['state'] == 'pending_customer';
  final review = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.medication_outlined),
      title: Text(waitingCustomer ? '用藥安排等待飼主確認' : '入住前請先核對用藥'),
      content: Text(
        waitingCustomer
            ? '已送出的用藥安排尚未經飼主同意，確認完成後再辦理入住。'
            : '這筆訂單有用藥需求，請先核對藥品、用量、日期與時間。核對完成後，再按入住。',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('返回訂單'),
        ),
        if (!waitingCustomer)
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('前往核對用藥'),
          ),
      ],
    ),
  );
  if (review == true && context.mounted) await onReview();
}
