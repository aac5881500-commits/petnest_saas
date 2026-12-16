// 檔案名稱：lib/features/platform/widgets/explore_sidebar.dart
// 功能說明：探索頁半隱藏會員欄。收合時只留把手或窄軌道，展開時以浮層蓋上內容。

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../member/pages/platform_member_rewards_page.dart';
import 'package:petnest_saas/features/platform/widgets/my_shops_section.dart';
import 'package:petnest_saas/features/platform/widgets/recent_shop_section.dart';

class ExplorePawHandle extends StatelessWidget {
  const ExplorePawHandle({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 2,
      shadowColor: colors.shadow.withValues(alpha: 0.2),
      borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
        child: SizedBox(
          width: 40,
          height: 44,
          child: Icon(Icons.pets, size: 20, color: colors.primary),
        ),
      ),
    );
  }
}

class ExploreMemberRail extends StatelessWidget {
  const ExploreMemberRail({
    super.key,
    this.expanded = false,
    required this.onToggle,
    required this.onMyStays,
    required this.onBookings,
    required this.onFavorites,
    required this.onRecent,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onMyStays;
  final VoidCallback onBookings;
  final VoidCallback onFavorites;
  final VoidCallback onRecent;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.pets, color: colors.primary),
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Text(
                        'PetNest',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: FilledButton.tonalIcon(
                  onPressed: onToggle,
                  icon: const Icon(Icons.person_outline),
                  label: const Text('我的 PetNest'),
                ),
              )
            else
              IconButton(
                tooltip: '我的 PetNest',
                onPressed: onToggle,
                icon: Icon(Icons.pets, color: colors.primary),
              ),
            _RailButton(
              expanded: expanded,
              tooltip: '我的旅店',
              icon: Icons.pets_outlined,
              onTap: onMyStays,
            ),
            _RailButton(
              expanded: expanded,
              tooltip: '我的預約',
              icon: Icons.event_outlined,
              onTap: onBookings,
            ),
            _RailButton(
              expanded: expanded,
              tooltip: '我的收藏',
              icon: Icons.favorite_border,
              onTap: onFavorites,
            ),
            _RailButton(
              expanded: expanded,
              tooltip: '最近瀏覽',
              icon: Icons.history,
              onTap: onRecent,
            ),
          ],
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    this.expanded = false,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final bool expanded;
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (expanded)
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 21),
            label: Text(tooltip),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
    );
  }
}

class ExploreMemberPanel extends StatelessWidget {
  const ExploreMemberPanel({
    super.key,
    required this.onClose,
    this.onMap,
    required this.onMyStays,
    required this.onBookings,
    required this.onFavorites,
    required this.onRecent,
    required this.stays,
    required this.loggedIn,
    required this.onOpenStay,
    this.stayError = false,
    this.showRecentEmpty = false,
  });

  final VoidCallback onClose;
  final VoidCallback? onMap;
  final VoidCallback onMyStays;
  final VoidCallback onBookings;
  final VoidCallback onFavorites;
  final VoidCallback onRecent;
  final List<ExploreStayShop> stays;
  final bool loggedIn;
  final ValueChanged<ExploreStayShop> onOpenStay;
  final bool stayError;
  final bool showRecentEmpty;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final List<ExploreStayShop> shown = stays.take(3).toList();
    return Material(
      color: colors.surface,
      elevation: 12,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 20),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: .5),
              ),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    child: const Icon(Icons.pets),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '我的 PetNest',
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loggedIn ? '旅店與預約，一處管理' : '探索店家，安排毛孩的日常',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '關閉會員選單',
                    onPressed: onClose,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Text(
                      '探索與會員',
                      style: text.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _PanelTile(
                    icon: Icons.travel_explore,
                    label: '繼續探索店家',
                    onTap: onClose,
                  ),
                  if (loggedIn) _MyShopsReturnTile(onClose: onClose),
                  if (onMap != null)
                    _PanelTile(
                      icon: Icons.map_outlined,
                      label: '地圖找店',
                      onTap: onMap!,
                    ),
                  const Divider(height: 24),
                  _PanelTile(
                    icon: Icons.pets_outlined,
                    label: '我的旅店',
                    onTap: onMyStays,
                  ),
                  _PanelTile(
                    icon: Icons.event_outlined,
                    label: '我的預約',
                    onTap: onBookings,
                  ),
                  _PanelTile(
                    icon: Icons.favorite_border,
                    label: '我的收藏',
                    onTap: onFavorites,
                  ),
                  _PanelTile(
                    icon: Icons.history,
                    label: '最近瀏覽',
                    onTap: onRecent,
                  ),
                  if (showRecentEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: RecentShopSection(compact: true),
                    ),
                  const Divider(height: 28),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Text('會員回饋'),
                  ),
                  for (final tab in MemberRewardTab.values)
                    _PanelTile(
                      icon: tab.icon,
                      label: tab.title,
                      onTap: () {
                        final navigator = Navigator.of(context);
                        onClose();
                        navigator.push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PlatformMemberRewardsPage(initialTab: tab),
                          ),
                        );
                      },
                    ),
                  const Divider(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '預約過的旅店',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (stayError)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('暫時讀不到預約紀錄'),
                    )
                  else if (!loggedIn)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('登入後可查看你的旅店與預約紀錄'),
                          const SizedBox(height: 10),
                          FilledButton.tonalIcon(
                            onPressed: onMyStays,
                            icon: const Icon(Icons.login),
                            label: const Text('登入查看'),
                          ),
                        ],
                      ),
                    )
                  else if (shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('你還沒有預約過的旅店'),
                    )
                  else
                    for (final shop in shown)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: _RecentStayTile(
                            shop: shop,
                            onTap: () => onOpenStay(shop),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelTile extends StatelessWidget {
  const _PanelTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 54,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: Icon(icon, size: 20),
      title: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: onTap,
    );
  }
}

class _RecentStayTile extends StatelessWidget {
  const _RecentStayTile({required this.shop, required this.onTap});

  final ExploreStayShop shop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              shop.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '已預約 ${shop.count} 次',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyShopsReturnTile extends StatelessWidget {
  const _MyShopsReturnTile({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const SizedBox.shrink();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return const SizedBox.shrink();

    return _ShopAccessTile(
      key: ValueKey(user.uid),
      uid: user.uid,
      onClose: onClose,
    );
  }
}

class _ShopAccessTile extends StatefulWidget {
  const _ShopAccessTile({super.key, required this.uid, required this.onClose});

  final String uid;
  final VoidCallback onClose;

  @override
  State<_ShopAccessTile> createState() => _ShopAccessTileState();
}

class _ShopAccessTileState extends State<_ShopAccessTile> {
  final _db = FirebaseFirestore.instance;
  late final _memberships = _db
      .collection('shop_members')
      .where('uid', isEqualTo: widget.uid)
      .snapshots();
  late final _ownedShops = _db
      .collection('shops')
      .where('ownerUid', isEqualTo: widget.uid)
      .limit(1)
      .snapshots();

  Widget _link(BuildContext context) => _PanelTile(
    icon: Icons.storefront_outlined,
    label: '回我的店家',
    onTap: () {
      final navigator = Navigator.of(context, rootNavigator: true);
      widget.onClose();
      navigator.pushReplacementNamed<void, void>('/home');
    },
  );

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _memberships,
    builder: (context, snapshot) {
      if (snapshot.data?.docs.any((doc) {
            final shopId = doc.data()['shopId'];
            return shopId is String &&
                shopId.isNotEmpty &&
                doc.id == '${shopId}_${widget.uid}';
          }) ==
          true) {
        return _link(context);
      }
      return StreamBuilder(
        stream: _ownedShops,
        builder: (context, owned) => owned.data?.docs.isNotEmpty == true
            ? _link(context)
            : const SizedBox.shrink(),
      );
    },
  );
}
