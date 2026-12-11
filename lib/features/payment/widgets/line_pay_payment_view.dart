import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class LinePayPaymentView extends StatelessWidget {
  const LinePayPaymentView({
    super.key,
    required this.paymentUrl,
    required this.onRefresh,
    this.onCancel,
    this.busy = false,
  });
  final String paymentUrl;
  final VoidCallback onRefresh;
  final VoidCallback? onCancel;
  final bool busy;
  static bool isAllowedUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.userInfo.isEmpty &&
        (!uri.hasPort || uri.port == 443) &&
        const ['web-pay.line.me', 'sandbox-web-pay.line.me'].contains(uri.host);
  }

  Future<void> _open(BuildContext context) async {
    if (!isAllowedUrl(paymentUrl)) return;
    var ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(paymentUrl),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {
      /* Do not expose the token-bearing URL in an error. */
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('無法開啟 LINE Pay，請允許開啟付款頁後重試。')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.open_in_new, size: 56),
            const SizedBox(height: 16),
            const Text(
              '前往 LINE Pay 付款',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '請在 LINE Pay 官方頁面完成付款。PetNest 不收集信用卡、卡片安全碼或付款密碼。付款後返回此頁，系統會更新訂單結果。',
              textAlign: TextAlign.center,
            ),
            if (paymentUrl.contains('sandbox-web-pay.line.me'))
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('測試環境：不進行正式收款。'),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy || !isAllowedUrl(paymentUrl)
                  ? null
                  : () => _open(context),
              child: const Text('開啟 LINE Pay'),
            ),
            TextButton(
              onPressed: busy ? null : onRefresh,
              child: Text(busy ? '正在查詢…' : '重新查詢付款'),
            ),
            if (onCancel != null)
              TextButton(
                onPressed: busy ? null : onCancel,
                child: const Text('取消這次付款'),
              ),
            if (!isAllowedUrl(paymentUrl))
              const Text('付款連結尚未取得或正在確認中。請重新查詢，避免重複付款。'),
          ],
        ),
      ),
    ),
  );
}
