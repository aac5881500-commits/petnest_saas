import 'package:flutter/material.dart';

const _profileInk = Color(0xFF26334B);
const _profileAccent = Color(0xFF52629A);
const _profileMuted = Color(0xFF657188);

class ShopProfileSecurityCard extends StatelessWidget {
  const ShopProfileSecurityCard({super.key, required this.onHelp});
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFF0F3FB),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFDEE4F3)),
    ),
    padding: const EdgeInsets.fromLTRB(18, 14, 12, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(9),
                child: Icon(
                  Icons.verified_user_outlined,
                  color: _profileAccent,
                  size: 21,
                ),
              ),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Text(
                '安心管理店家資料',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _profileInk,
                ),
              ),
            ),
            IconButton(
              onPressed: onHelp,
              tooltip: '資料修改說明',
              icon: const Icon(Icons.help_outline, color: _profileAccent),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '重要資料變更，平台核准才生效。',
          style: TextStyle(height: 1.5, color: _profileInk),
        ),
        const SizedBox(height: 4),
        const Text(
          '審核期間原資料照常使用，社群與顯示設定可直接儲存。',
          style: TextStyle(fontSize: 13, height: 1.6, color: _profileMuted),
        ),
      ],
    ),
  );
}

class ShopProfileSection extends StatelessWidget {
  const ShopProfileSection({
    super.key,
    required this.title,
    required this.icon,
    required this.directEdit,
    required this.children,
    this.footer,
  });
  final String title;
  final IconData icon;
  final bool directEdit;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE7E4DE)),
    ),
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 21, color: _profileAccent),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                  color: _profileInk,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            decoration: BoxDecoration(
              color: directEdit
                  ? const Color(0xFFEDF5F0)
                  : const Color(0xFFF2F3F8),
              borderRadius: BorderRadius.circular(7),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Text(
              directEdit ? '可直接儲存' : '變更需平台審核',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: directEdit ? const Color(0xFF427158) : _profileMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        ...children,
        if (footer != null) ...[
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF0EDE9)),
          const SizedBox(height: 12),
          footer!,
        ],
      ],
    ),
  );
}

Future<void> showShopProfileReviewHelp(BuildContext context) {
  if (MediaQuery.sizeOf(context).width < 720) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '為什麼需要平台審核？',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _profileInk,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '關閉說明',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: ShopProfileReviewHelpContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('為什麼需要平台審核？'),
      content: const SizedBox(
        width: 520,
        child: SingleChildScrollView(child: ShopProfileReviewHelpContent()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('我知道了'),
        ),
      ],
    ),
  );
}

class ShopProfileReviewHelpContent extends StatelessWidget {
  const ShopProfileReviewHelpContent({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '為降低詐騙冒用，或帳號遭盜用後被更換店家資料、收款帳號的風險，平台會協助確認重要資料的異動，保障店家與顧客的交易安全。',
        style: TextStyle(height: 1.7, color: _profileInk),
      ),
      SizedBox(height: 16),
      DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFFF0F3FB),
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Text(
            '審核期間，原資料與收款帳號維持不變；新資料核准後才會生效。',
            style: TextStyle(
              height: 1.6,
              color: _profileAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      SizedBox(height: 20),
      Text(
        '只把關重要變更，日常設定照常管理',
        style: TextStyle(fontWeight: FontWeight.w800, color: _profileInk),
      ),
      SizedBox(height: 8),
      Text(
        '店名、特寵字號、統編、電話、營業地址與收款帳號需要提出申請。社群連結與顯示設定可直接儲存，日常管理不必逐項等待審核。',
        style: TextStyle(height: 1.7, color: _profileMuted),
      ),
      SizedBox(height: 20),
      Text(
        '修改流程',
        style: TextStyle(fontWeight: FontWeight.w800, color: _profileInk),
      ),
      SizedBox(height: 10),
      _ReviewStep(number: '1', text: '填寫新資料與修改原因'),
      _ReviewStep(number: '2', text: '送出申請，由平台協助確認'),
      _ReviewStep(number: '3', text: '核准後更新，申請紀錄可隨時查看'),
      SizedBox(height: 10),
      Text(
        '若需補充資料，請依申請紀錄中的平台回覆處理。已認證店家核准變更地址後，需重新確認認證及公開資格。',
        style: TextStyle(fontSize: 12, height: 1.7, color: _profileMuted),
      ),
    ],
  );
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.number, required this.text});
  final String number;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFF0F3FB),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: _profileAccent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(height: 1.6, color: _profileInk),
          ),
        ),
      ],
    ),
  );
}
