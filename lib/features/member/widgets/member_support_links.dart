import 'package:flutter/material.dart';
import 'package:petnest_saas/features/platform/pages/platform_shop_list_page.dart';
import '../pages/member_contact_platform_page.dart';

void openCustomerPlatformHome(BuildContext context) {
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const PlatformShopListPage()),
    (route) => false,
  );
}

class MemberSupportLinks extends StatelessWidget {
  const MemberSupportLinks({
    super.key,
    required this.shopId,
    this.onContact,
    this.onHome,
  });
  final String shopId;
  final VoidCallback? onContact;
  final VoidCallback? onHome;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 20),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF0E8FA), Color(0xFFF7F2FC)],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(6, 4, 6, 12),
          child: Row(
            children: [
              Icon(Icons.support_agent, color: Color(0xFF8061A8)),
              SizedBox(width: 8),
              Text(
                '幫助與支援',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF59466D),
                ),
              ),
            ],
          ),
        ),
        _SupportRow(
          icon: Icons.chat_bubble_outline_rounded,
          title: '聯絡平台',
          subtitle: '帳號協助、平台異常與意見回饋',
          onTap:
              onContact ??
              () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MemberContactPlatformPage(shopId: shopId),
                ),
              ),
        ),
        const SizedBox(height: 9),
        _SupportRow(
          icon: Icons.home_outlined,
          title: '回平台首頁',
          subtitle: '回到 PetNest，探索更多旅店',
          onTap: onHome ?? () => openCustomerPlatformHome(context),
        ),
      ],
    ),
  );
}

class _SupportRow extends StatelessWidget {
  const _SupportRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .9),
    borderRadius: BorderRadius.circular(15),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: Icon(icon, color: const Color(0xFF8061A8)),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF393044),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Color(0xFF887B94)),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF9B88AF),
      ),
      onTap: onTap,
    ),
  );
}

class CustomerPlatformMenu extends StatelessWidget {
  const CustomerPlatformMenu({
    super.key,
    this.enabled = true,
    this.onReturnToDashboard,
  });
  final bool enabled;
  final VoidCallback? onReturnToDashboard;
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: '平台選單',
    enabled: enabled,
    icon: const Icon(Icons.more_vert_rounded),
    onSelected: (item) {
      if (item == 'dashboard') {
        onReturnToDashboard?.call();
      } else {
        openCustomerPlatformHome(context);
      }
    },
    itemBuilder: (_) => [
      const PopupMenuItem(
        value: 'home',
        child: Row(
          children: [
            Icon(Icons.home_outlined),
            SizedBox(width: 10),
            Text('回平台首頁'),
          ],
        ),
      ),
      if (onReturnToDashboard != null)
        const PopupMenuItem(
          value: 'dashboard',
          child: Row(
            children: [
              Icon(Icons.dashboard_outlined),
              SizedBox(width: 10),
              Text('回後台'),
            ],
          ),
        ),
    ],
  );
}
