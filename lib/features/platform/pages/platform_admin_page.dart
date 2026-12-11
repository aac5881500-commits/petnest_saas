import 'platform_line_pay_review_page.dart';
// 檔案名稱：lib/features/platform/pages/platform_admin_page.dart
// 功能說明：平台管理入口，包含店家管理、方案付款、平台操作紀錄。
// 🛠️ 平台後台主頁
// 進入頁面前會透過 PlatformAdminService 驗證平台人員身分與啟用狀態。
// 桌機（寬度 >= 900）與手機共用同一份入口、權限判斷與導頁。

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/platform_permission_keys.dart';
import '../../../core/constants/platform_root_admin.dart';
import '../../../core/models/platform_admin_model.dart';
import '../../../core/services/platform_admin_service.dart';
import 'platform_account_delete_request_page.dart';
import 'platform_activation_code_manage_page.dart';
import 'platform_sales_rep_manage_page.dart';
import 'platform_subscription_payment_page.dart';
import 'platform_sales_performance_page.dart';
import 'platform_contact_request_list_page.dart';
import 'platform_member_manage_page.dart';
import 'platform_payment_review_page.dart';
import 'platform_policy_manage_page.dart';
import 'platform_review_manage_page.dart';
import 'platform_shop_manage_page.dart';
import 'platform_legal_pet_directory_page.dart';
import 'platform_shop_request_manage_page.dart';
import 'platform_user_management_page.dart';
import 'platform_media_library_page.dart';
import '../widgets/platform_security_monitor_card.dart';
import '../widgets/platform_owner_change_notices.dart';

const double _kDesktopBreakpoint = 900;
const double _kDesktopThreeColumnBreakpoint = 1200;
const double _kDesktopMaxWidth = 1480;

class PlatformAdminPage extends StatelessWidget {
  const PlatformAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlatformAdminModel?>(
      future: PlatformAdminService.instance.getCurrentAdmin(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('平台後台')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '讀取平台權限失敗：${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final currentAdmin = snapshot.data;

        final isRootAdmin = PlatformRootAdmin.isRoot(
          PlatformAdminService.instance.currentUserId,
        );

        bool hasPermission(String permission) {
          return isRootAdmin ||
              PlatformAdminService.instance.adminHasPermission(
                currentAdmin,
                permission,
              );
        }

        bool hasAnyPermission(List<String> permissions) {
          return permissions.any(hasPermission);
        }

        final canAccess =
            isRootAdmin || (currentAdmin != null && currentAdmin.enabled);

        if (!canAccess) {
          return Scaffold(
            appBar: AppBar(title: const Text('平台後台')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 56, color: Colors.orange),
                    SizedBox(height: 16),
                    Text(
                      '你沒有平台後台使用權限',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('此帳號不是平台人員，或平台帳號目前已被停用。', textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('平台後台')),
          body: _PlatformAdminBody(
            hasPermission: hasPermission,
            hasAnyPermission: hasAnyPermission,
          ),
        );
      },
    );
  }
}

class _PlatformAdminBody extends StatelessWidget {
  const _PlatformAdminBody({
    required this.hasPermission,
    required this.hasAnyPermission,
  });

  final bool Function(String permission) hasPermission;
  final bool Function(List<String> permissions) hasAnyPermission;

  @override
  Widget build(BuildContext context) {
    final sections = _platformAdminSections(
      openPage: (page) {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
      },
      hasPermission: hasPermission,
      hasAnyPermission: hasAnyPermission,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _kDesktopBreakpoint) {
          return _buildDesktopPlatformDashboard(
            context,
            sections,
            constraints.maxWidth,
            showSecurity: hasPermission(
              PlatformPermissionKeys.viewPlatformLogs,
            ),
          );
        }
        return _buildMobilePlatformDashboard(
          context,
          sections,
          showSecurity: hasPermission(PlatformPermissionKeys.viewPlatformLogs),
        );
      },
    );
  }
}

class _PlatformBadgeStreams {
  const _PlatformBadgeStreams({
    required this.shopRequests,
    required this.contactRequests,
    required this.paymentReviews,
    required this.deleteRequests,
  });

  factory _PlatformBadgeStreams.live() {
    final firestore = FirebaseFirestore.instance;
    return _PlatformBadgeStreams(
      shopRequests: firestore
          .collection('shop_change_requests')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      contactRequests: firestore
          .collection('platform_contact_requests')
          .where('status', isEqualTo: 'open')
          .snapshots(),
      paymentReviews: firestore
          .collection('shops')
          .where('paymentSetting.reviewStatus', isEqualTo: 'pending')
          .snapshots(),
      deleteRequests: firestore
          .collection('account_delete_requests')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
    );
  }

  final Stream<QuerySnapshot<Map<String, dynamic>>> shopRequests;
  final Stream<QuerySnapshot<Map<String, dynamic>>> contactRequests;
  final Stream<QuerySnapshot<Map<String, dynamic>>> paymentReviews;
  final Stream<QuerySnapshot<Map<String, dynamic>>> deleteRequests;
}

class _PlatformEntry {
  const _PlatformEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeStream,
    this.sensitive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Stream<QuerySnapshot<Map<String, dynamic>>>? badgeStream;
  final bool sensitive;
}

class _PlatformSection {
  const _PlatformSection({
    required this.icon,
    required this.title,
    required this.helper,
    required this.entries,
  });

  final IconData icon;
  final String title;
  final String helper;
  final List<_PlatformEntry> entries;
}

List<_PlatformSection> _platformAdminSections({
  required void Function(Widget page) openPage,
  required bool Function(String permission) hasPermission,
  required bool Function(List<String> permissions) hasAnyPermission,
  _PlatformBadgeStreams? badgeStreams,
}) {
  _PlatformBadgeStreams? cachedBadges;
  _PlatformBadgeStreams badges() {
    return cachedBadges ??= badgeStreams ?? _PlatformBadgeStreams.live();
  }

  final shopEntries = <_PlatformEntry>[
    if (hasAnyPermission([
      PlatformPermissionKeys.viewShops,
      PlatformPermissionKeys.manageShopStatus,
      PlatformPermissionKeys.manageShopSubscriptions,
    ]))
      _PlatformEntry(
        icon: Icons.storefront,
        title: '店家管理',
        subtitle: '管理公開狀態、停權、方案與付款到期日',
        onTap: () => openPage(const PlatformShopManagePage()),
      ),
    if (hasAnyPermission([
      PlatformPermissionKeys.viewShops,
      PlatformPermissionKeys.manageShopStatus,
      PlatformPermissionKeys.reviewShopRequests,
    ]))
      _PlatformEntry(
        icon: Icons.account_balance_outlined,
        title: '業者資料庫',
        subtitle: '農業部合法特定寵物業名單、字號對應與聯繫進度',
        onTap: () => openPage(const PlatformLegalPetDirectoryPage()),
      ),
    if (hasPermission(PlatformPermissionKeys.reviewShopRequests))
      _PlatformEntry(
        icon: Icons.approval_outlined,
        title: '店家申請中心',
        subtitle: '審核店家資料修改、認證與公開申請',
        badgeStream: badges().shopRequests,
        onTap: () => openPage(const PlatformShopRequestManagePage()),
      ),
    if (hasPermission(PlatformPermissionKeys.manageSupportRequests))
      _PlatformEntry(
        icon: Icons.support_agent,
        title: '聯絡平台案件',
        subtitle: '查看店主送出的問題、需求與回報紀錄',
        badgeStream: badges().contactRequests,
        onTap: () => openPage(const PlatformContactRequestListPage()),
      ),
  ];

  final paymentReviewEntries = <_PlatformEntry>[
    if (hasAnyPermission([
      PlatformPermissionKeys.viewPaymentStatus,
      PlatformPermissionKeys.reviewPaymentApplications,
    ]))
      _PlatformEntry(
        icon: Icons.account_balance_wallet_outlined,
        title: '綠界金流審核',
        subtitle: '審核店家綠界申請、付款方式與金流啟用狀態',
        badgeStream: badges().paymentReviews,
        onTap: () => openPage(const PlatformPaymentReviewPage()),
      ),
    if (hasPermission(PlatformPermissionKeys.reviewPaymentApplications))
      _PlatformEntry(
        icon: Icons.payment,
        title: 'LINE Pay 金流審核',
        subtitle: '審核店家 LINE Pay 申請與停用狀態',
        onTap: () => openPage(const PlatformLinePayReviewPage()),
      ),
  ];

  final billingEntries = <_PlatformEntry>[
    if (hasPermission(PlatformPermissionKeys.manageShopSubscriptions))
      _PlatformEntry(
        icon: Icons.payments,
        title: '調整店家方案',
        subtitle: '選擇店家，管理方案、付款期限與功能開關',
        onTap: () => openPage(const PlatformShopManagePage()),
      ),
    if (hasPermission(PlatformPermissionKeys.manageSubscriptionFinance))
      _PlatformEntry(
        icon: Icons.receipt_long_outlined,
        title: '登記訂閱收款',
        subtitle: '登記與核對店家的訂閱款項',
        onTap: () => openPage(const PlatformSubscriptionPaymentPage()),
      ),
  ];

  final salesEntries = <_PlatformEntry>[
    if (hasAnyPermission([
      PlatformPermissionKeys.manageActivationCodes,
      PlatformPermissionKeys.viewOwnActivationCodes,
    ]))
      _PlatformEntry(
        icon: Icons.key_outlined,
        title: '激活碼管理',
        subtitle: '建立創店激活碼、查看業務、試用天數與使用狀態',
        onTap: () => openPage(const PlatformActivationCodeManagePage()),
      ),
    if (hasAnyPermission([
      PlatformPermissionKeys.manageSales,
      PlatformPermissionKeys.viewSales,
      PlatformPermissionKeys.viewOwnSales,
    ]))
      _PlatformEntry(
        icon: Icons.badge_outlined,
        title: '業務管理',
        subtitle: '從平台會員指派業務，並查看負責店家與激活碼',
        onTap: () => openPage(const PlatformSalesRepManagePage()),
      ),
    if (hasAnyPermission([
      PlatformPermissionKeys.manageSales,
      PlatformPermissionKeys.viewOwnSales,
      PlatformPermissionKeys.viewOwnCommission,
      PlatformPermissionKeys.manageSubscriptionFinance,
    ]))
      _PlatformEntry(
        icon: Icons.insights_outlined,
        title: '業務業績與分潤',
        subtitle: '依月份看開發業績，並與目前負責的付費店家分開',
        onTap: () => openPage(const PlatformSalesPerformancePage()),
      ),
  ];

  final memberEntries = <_PlatformEntry>[
    if (hasAnyPermission([
      PlatformPermissionKeys.viewPlatformMembers,
      PlatformPermissionKeys.managePlatformMembers,
    ]))
      _PlatformEntry(
        icon: Icons.people_alt_outlined,
        title: '平台會員管理',
        subtitle: '管理平台會員、封鎖狀態與平台備註',
        onTap: () => openPage(const PlatformMemberManagePage()),
      ),
    if (hasPermission(PlatformPermissionKeys.manageAccountDeleteRequests))
      _PlatformEntry(
        icon: Icons.delete_outline,
        title: '帳號刪除申請',
        subtitle: '查看會員刪除帳號申請與處理狀態',
        badgeStream: badges().deleteRequests,
        sensitive: true,
        onTap: () => openPage(const PlatformAccountDeleteRequestPage()),
      ),
  ];

  final settingEntries = <_PlatformEntry>[
    if (hasPermission(PlatformPermissionKeys.managePlatformAdmins))
      _PlatformEntry(
        icon: Icons.admin_panel_settings_outlined,
        title: '平台人員與權限',
        subtitle: '新增平台員工、分配個別權限與停用帳號',
        sensitive: true,
        onTap: () => openPage(const PlatformUserManagementPage()),
      ),
    if (hasPermission(PlatformPermissionKeys.managePlatformMedia))
      _PlatformEntry(
        icon: Icons.collections_outlined,
        title: '外觀圖庫',
        subtitle: '上傳並管理店家可選用的頁面與卡片背景',
        onTap: () => openPage(const PlatformMediaLibraryPage()),
      ),
    if (hasPermission(PlatformPermissionKeys.managePlatformReviews))
      _PlatformEntry(
        icon: Icons.rate_review_outlined,
        title: '評價管理',
        subtitle: '查看全平台評價、店家回覆與處理不當評論',
        onTap: () => openPage(const PlatformReviewManagePage()),
      ),
    if (hasPermission(PlatformPermissionKeys.managePlatformPolicies))
      _PlatformEntry(
        icon: Icons.article_outlined,
        title: '平台條款管理',
        subtitle: '管理平台會員條款與創店主條款版本',
        onTap: () => openPage(const PlatformPolicyManagePage()),
      ),
  ];

  return [
    if (shopEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.storefront,
        title: '店家管理',
        helper: '店家狀態、申請與客服案件',
        entries: shopEntries,
      ),
    if (billingEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.payments,
        title: '方案與收費',
        helper: '方案內容、繳費期限與平台收款',
        entries: billingEntries,
      ),
    if (paymentReviewEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.account_balance_outlined,
        title: '店家金流審核',
        helper: '審核店家向顧客收款的服務',
        entries: paymentReviewEntries,
      ),
    if (salesEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.badge_outlined,
        title: '業務與開店',
        helper: '激活碼、業務指派與分潤',
        entries: salesEntries,
      ),
    if (memberEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.people_alt_outlined,
        title: '會員管理',
        helper: '會員資料與帳號刪除申請',
        entries: memberEntries,
      ),
    if (settingEntries.isNotEmpty)
      _PlatformSection(
        icon: Icons.settings_outlined,
        title: '平台設定',
        helper: '人員權限、圖庫、評價與條款',
        entries: settingEntries,
      ),
  ];
}

Widget _buildDesktopPlatformDashboard(
  BuildContext context,
  List<_PlatformSection> sections,
  double viewportWidth, {
  bool showSecurity = false,
}) {
  final inset = MediaQuery.paddingOf(context);
  final columns = viewportWidth >= _kDesktopThreeColumnBreakpoint ? 3 : 2;

  return Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kDesktopMaxWidth),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          32 + inset.left,
          12,
          32 + inset.right,
          32 + inset.bottom,
        ),
        children: [
          if (showSecurity) const PlatformOwnerChangeNotices(),
          if (showSecurity) const PlatformSecurityMonitorCard(),
          if (sections.isEmpty)
            const _PlatformEmptyEntries()
          else
            for (var i = 0; i < sections.length; i++) ...[
              _PlatformSectionHeader(
                icon: sections[i].icon,
                title: sections[i].title,
                helper: sections[i].helper,
              ),
              const SizedBox(height: 8),
              _DesktopEntryGrid(entries: sections[i].entries, columns: columns),
              if (i != sections.length - 1) const SizedBox(height: 24),
            ],
        ],
      ),
    ),
  );
}

Widget _buildMobilePlatformDashboard(
  BuildContext context,
  List<_PlatformSection> sections, {
  bool showSecurity = false,
}) {
  final inset = MediaQuery.paddingOf(context);

  return ListView(
    padding: EdgeInsets.fromLTRB(
      16 + inset.left,
      12,
      16 + inset.right,
      24 + inset.bottom,
    ),
    children: [
      if (showSecurity) const PlatformOwnerChangeNotices(),
      if (showSecurity) const PlatformSecurityMonitorCard(),
      if (sections.isEmpty)
        const _PlatformEmptyEntries()
      else
        for (var i = 0; i < sections.length; i++) ...[
          _PlatformSectionHeader(
            icon: sections[i].icon,
            title: sections[i].title,
          ),
          const SizedBox(height: 8),
          Material(
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var j = 0; j < sections[i].entries.length; j++) ...[
                  if (j > 0) const Divider(height: 1, indent: 68),
                  _EntryTile(entry: sections[i].entries[j]),
                ],
              ],
            ),
          ),
          if (i != sections.length - 1) const SizedBox(height: 20),
        ],
    ],
  );
}

class _PlatformEmptyEntries extends StatelessWidget {
  const _PlatformEmptyEntries();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Text(
          '目前沒有可使用的平台功能',
          style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
        ),
      ),
    );
  }
}

class _PlatformSectionHeader extends StatelessWidget {
  const _PlatformSectionHeader({
    required this.icon,
    required this.title,
    this.helper,
  });

  final IconData icon;
  final String title;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      header: true,
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: colors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (helper != null)
            Text(helper!, style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _DesktopEntryGrid extends StatelessWidget {
  const _DesktopEntryGrid({required this.entries, required this.columns});

  final List<_PlatformEntry> entries;
  final int columns;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final rows = <Widget>[];

    for (var i = 0; i < entries.length; i += columns) {
      final end = i + columns < entries.length ? i + columns : entries.length;
      final slice = entries.sublist(i, end);
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: gap));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: gap),
                Expanded(
                  child: c < slice.length
                      ? Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          color: Theme.of(context).colorScheme.surface,
                          child: _EntryTile(entry: slice[c]),
                        )
                      : const SizedBox(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

class _PendingCountBadge extends StatelessWidget {
  const _PendingCountBadge({required this.stream});

  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        if (count <= 0) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final _PlatformEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: entry.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: entry.sensitive
                    ? colors.tertiaryContainer
                    : colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Icon(
                  entry.icon,
                  size: 20,
                  color: entry.sensitive
                      ? colors.onTertiaryContainer
                      : colors.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    entry.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.45,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (entry.badgeStream != null)
              _PendingCountBadge(stream: entry.badgeStream!),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: colors.onSurfaceVariant, size: 18),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
List<({String title, List<String> entries})> debugPlatformAdminCatalog({
  required bool Function(String permission) hasPermission,
  required bool Function(List<String> permissions) hasAnyPermission,
}) {
  final empty = Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
  final sections = _platformAdminSections(
    openPage: (_) {},
    hasPermission: hasPermission,
    hasAnyPermission: hasAnyPermission,
    badgeStreams: _PlatformBadgeStreams(
      shopRequests: empty,
      contactRequests: empty,
      paymentReviews: empty,
      deleteRequests: empty,
    ),
  );

  return [
    for (final section in sections)
      (
        title: section.title,
        entries: [for (final entry in section.entries) entry.title],
      ),
  ];
}

@visibleForTesting
Widget debugPlatformAdminDashboardPreview() {
  final empty = Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
  final sections = _platformAdminSections(
    openPage: (_) {},
    hasPermission: (_) => true,
    hasAnyPermission: (_) => true,
    badgeStreams: _PlatformBadgeStreams(
      shopRequests: empty,
      contactRequests: empty,
      paymentReviews: empty,
      deleteRequests: empty,
    ),
  );

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= _kDesktopBreakpoint) {
        return _buildDesktopPlatformDashboard(
          context,
          sections,
          constraints.maxWidth,
        );
      }
      return _buildMobilePlatformDashboard(context, sections);
    },
  );
}
