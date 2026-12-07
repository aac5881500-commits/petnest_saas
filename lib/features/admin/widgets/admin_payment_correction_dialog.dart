import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/booking_payment_proof_function_service.dart';

class AdminPaymentCorrectionDialog extends StatefulWidget {
  const AdminPaymentCorrectionDialog({
    super.key,
    required this.bookingId,
    required this.expectedProofId,
  });
  final String bookingId, expectedProofId;
  @override
  State<AdminPaymentCorrectionDialog> createState() =>
      _AdminPaymentCorrectionDialogState();
}

class _AdminPaymentCorrectionDialogState
    extends State<AdminPaymentCorrectionDialog> {
  final controller = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final reason = controller.text.trim();
    if (reason.isEmpty) {
      setState(() => error = '請填寫需要客戶修正的原因');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await BookingPaymentProofFunctionService.instance.requestCorrection(
        bookingId: widget.bookingId,
        reason: reason,
        expectedProofId: widget.expectedProofId,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = BookingPaymentProofFunctionService.userMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('請客戶重新回傳'),
    content: SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('原照片會保留，客戶會看到退回原因並可重新上傳。這個操作不會更動入帳金額。'),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            enabled: !busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: '退回原因',
              hintText: '例如：照片不是這筆轉帳，請重傳正確截圖',
              errorText: error,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context, false),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: busy ? null : submit,
        child: Text(busy ? '處理中…' : '退回並開放重傳'),
      ),
    ],
  );
}
