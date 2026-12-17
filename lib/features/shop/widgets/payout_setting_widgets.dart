import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shared presentation only; payment approval and credentials stay on the server.
class PayoutSettingsList extends StatelessWidget {
  const PayoutSettingsList({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => ListView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ],
  );
}

class PayoutSection extends StatelessWidget {
  const PayoutSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
  });
  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class PayoutCommissionNotice extends StatelessWidget {
  const PayoutCommissionNotice({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => showPayoutFees(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '訂單抽成 0%',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '金流交易手續費另計',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '費用說明',
                  style: TextStyle(fontSize: 12, color: colors.primary),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PayoutPrivacyNotice extends StatelessWidget {
  const PayoutPrivacyNotice({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            '卡號、有效期限、CVV 與付款驗證資料由第三方付款頁處理，PetNest 不收集或儲存。平台只保留訂單、金額、交易編號與付款狀態等簡易紀錄。',
            style: TextStyle(fontSize: 12, height: 1.6),
          ),
        ),
      ],
    ),
  );
}

class PayoutSetupGuide extends StatelessWidget {
  const PayoutSetupGuide({super.key, required this.provider});
  final String provider;
  @override
  Widget build(BuildContext context) => PayoutSection(
    title: '$provider 線上收款',
    icon: Icons.touch_app_outlined,
    subtitle: '每間店使用自己的商店帳號與收款合約。',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final step in ['1  申請商店帳號', '2  填資料送審', '3  核准後啟用'])
              Chip(
                label: Text(step),
                visualDensity: VisualDensity.compact,
                side: BorderSide.none,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          '金流商的商店資格審核與 PetNest 平台審核各自獨立；填好資料不代表已能正式收款。',
          style: TextStyle(height: 1.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (provider == 'LINE Pay')
              TextButton.icon(
                onPressed: () => _openOfficial(
                  context,
                  'https://developers-pay.line.me/sandbox',
                ),
                icon: const Icon(Icons.science_outlined, size: 18),
                label: const Text('申請測試帳號'),
              ),
            TextButton.icon(
              onPressed: () => _openOfficial(
                context,
                provider == 'LINE Pay'
                    ? 'https://pay.line.me/portal/tw/business/payment-service'
                    : 'https://vendor.ecpay.com.tw/',
              ),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(provider == 'LINE Pay' ? '正式商店申請說明' : '前往綠界商店後台'),
            ),
          ],
        ),
      ],
    ),
  );
}

class PayoutGatewayStatus extends StatelessWidget {
  const PayoutGatewayStatus({
    super.key,
    required this.status,
    required this.label,
    required this.testEnvironment,
    required this.enabled,
    this.suspended = false,
    this.reason = '',
  });
  final String status, label, reason;
  final bool testEnvironment, enabled, suspended;
  @override
  Widget build(BuildContext context) {
    final approved = status == 'approved';
    final color = suspended || status == 'rejected'
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    final String next = suspended
        ? '平台已暫停此金流，請聯絡平台管理員。'
        : status == 'pending'
        ? '資料已送出，請等待平台審核。審核期間暫時不能修改串接資料。'
        : approved
        ? enabled
              ? testEnvironment
                    ? '已開啟測試付款，不會進行正式收款。'
                    : '已啟用，會員可在結帳時使用此付款方式。'
              : '審核已通過，請開啟下方收款開關。'
        : status == 'rejected'
        ? '請依退回原因修正資料，再重新送審。'
        : '下一步：準備商店串接資料，填寫下方欄位並送審。';
    return PayoutSection(
      title: '審核與收款狀態',
      icon: Icons.fact_check_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: Icon(
                  approved && !suspended
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 18,
                  color: color,
                ),
                label: Text(suspended ? '平台已暫停' : label),
              ),
              Chip(label: Text(testEnvironment ? '測試環境 · 不正式收款' : '正式環境')),
            ],
          ),
          const SizedBox(height: 10),
          Text(next, style: const TextStyle(height: 1.6)),
          if (reason.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('退回原因：$reason', style: TextStyle(color: color)),
            ),
        ],
      ),
    );
  }
}

Future<void> _openOfficial(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    /* Show a safe message without exposing any input. */
  }
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('暫時無法開啟官方網站，請稍後再試。')));
  }
}

void showPayoutFees(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * .88,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '收款費用說明',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      tooltip: '關閉費用說明',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Text(
                  'PetNest 不對任何訂單抽成。以下是金流商向店家收取的費用參考，不會自動加在客人的訂單金額上。',
                  style: TextStyle(height: 1.6),
                ),
                const SizedBox(height: 20),
                const _FeeRow(
                  name: '到店付款',
                  rate: 'PetNest 抽成 0%',
                  detail: '由店家自行收款；其他收款工具的費用依各自約定。',
                ),
                const _FeeRow(
                  name: '銀行直接轉帳',
                  rate: '依銀行規定',
                  detail: '客人直接匯入店家帳戶，跨行等費用依銀行規定；與綠界 ATM 虛擬帳號不同。',
                ),
                const SizedBox(height: 12),
                const Text(
                  '綠界｜一般賣家公開費率',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const _FeeRow(
                  name: '國內信用卡',
                  rate: '每筆 2.75%',
                  detail: '最低 NT\$5（未稅）；另收 NT\$1 信用卡訂單處理費（含稅）。',
                ),
                const _FeeRow(
                  name: 'ATM 虛擬帳號',
                  rate: '每筆 1%',
                  detail: '最低 NT\$15（未稅）。',
                ),
                const _FeeRow(
                  name: '超商代碼',
                  rate: '每筆 NT\$31',
                  detail: '未稅；此處為代碼繳費，非超商取貨付款。',
                ),
                const Text(
                  '上述綠界手續費須另加 5% 營業稅；NT\$1 訂單處理費已含稅。特約賣家、其他卡別或分期依另訂合約；提領、退款等其他費用請查官方。',
                  style: TextStyle(fontSize: 12, height: 1.6),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _openOfficial(
                      sheetContext,
                      'https://www.ecpay.com.tw/Business/payment_fees?type=p',
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('綠界官方費率'),
                  ),
                ),
                const Divider(height: 24),
                const Text(
                  'LINE Pay｜網路商店公開費率',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const _FeeRow(
                  name: 'LINE Pay 線上付款',
                  rate: '每筆 3%（未稅）',
                  detail: '加計 5% 營業稅後約為交易金額的 3.15%。實際費率依商店合約。',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _openOfficial(
                      sheetContext,
                      'https://pay.line.me/portal/tw/business/payment-service',
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('LINE Pay 官方費率'),
                  ),
                ),
                const Divider(height: 24),
                const Text(
                  '官方資料查核：2026/12/13。費率可能調整，實際扣款、最低費用、稅額與四捨五入依各金流商公告及店家合約為準。此頁不作為實際結算明細。',
                  style: TextStyle(fontSize: 12, height: 1.6),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.name, required this.rate, required this.detail});
  final String name, rate, detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              rate,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}
