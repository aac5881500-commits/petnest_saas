import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';

class StoreCancelOrderDialog extends StatefulWidget {
  const StoreCancelOrderDialog({super.key, required this.order});
  final StoreOrderModel order;
  @override
  State<StoreCancelOrderDialog> createState() => _StoreCancelOrderDialogState();
}

class _StoreCancelOrderDialogState extends State<StoreCancelOrderDialog> {
  final _reason = TextEditingController();
  bool _acknowledged = false;
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('確認取消訂單'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.order.orderCode),
            Text(
              widget.order.isPaid
                  ? '此訂單已付款。取消會依既有流程回補庫存及處理點數；款項退款必須另外確認，不能視為已退款。'
                  : '取消後將依既有流程釋放庫存保留；若付款仍在處理中，請再核對金流結果。',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLength: 200,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '取消原因（必填）',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.order.isPaid)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _acknowledged,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('我了解取消訂單不代表款項已退款'),
                onChanged: (value) =>
                    setState(() => _acknowledged = value == true),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('保留訂單'),
      ),
      FilledButton(
        onPressed:
            _reason.text.trim().isNotEmpty &&
                (!widget.order.isPaid || _acknowledged)
            ? () => Navigator.pop(context, _reason.text.trim())
            : null,
        child: const Text('確認取消'),
      ),
    ],
  );
}
