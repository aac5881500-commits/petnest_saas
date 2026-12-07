import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';

/// A read-only receipt confirmation. Amount adjustments belong to settlement.
class AdminInitialPaymentConfirmDialog extends StatelessWidget {
  const AdminInitialPaymentConfirmDialog({
    super.key,
    required this.choice,
    required this.methodLabel,
    this.onRequestCorrection,
  });
  final Future<bool> Function()? onRequestCorrection;
  final InitialPaymentChoice choice;
  final String methodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              choice.confirmButtonLabel,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: .45),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '本次確認金額',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'NT\$ ${choice.amount}',
                    key: const Key('initial-payment-confirm-amount'),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _detail(context, '付款方式', methodLabel),
            const SizedBox(height: 10),
            _detail(context, '付款類型', choice.typeLabel),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '請核對已實際收到這筆款項，再確認入帳。需要更改金額，請至「調整結算」。',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        if (onRequestCorrection != null)
          TextButton.icon(
            key: const Key('initial-payment-request-correction'),
            onPressed: () async {
              final done = await onRequestCorrection!();
              if (done && context.mounted) Navigator.pop(context, false);
            },
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text('請客戶重新回傳'),
          ),

        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('返回'),
        ),
        FilledButton.icon(
          key: const Key('initial-payment-confirm-submit'),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(choice.confirmButtonLabel),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
        ),
      ],
    );
  }

  Widget _detail(BuildContext context, String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}
