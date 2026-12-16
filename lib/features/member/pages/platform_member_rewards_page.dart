import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../auth/pages/login_page.dart';
import '../../../core/models/member_point_model.dart';
import '../../../core/models/member_coupon_model.dart';
import '../../../core/models/point_redemption_model.dart';
import '../widgets/member_empty_state.dart';
import '../widgets/member_lifestyle_tile.dart';
import '../widgets/member_platform_style.dart';
import 'member_point_detail_page.dart';
import 'member_coupon_page.dart';
import 'member_point_redemption_page.dart';

enum MemberRewardTab {
  points(
    '我的點數',
    '點數',
    'member_points',
    Icons.stars_outlined,
    Color(0xFFEDE3FB),
  ),
  coupons(
    '我的優惠券',
    '優惠券',
    'member_coupons',
    Icons.confirmation_number_outlined,
    Color(0xFFEAF4CE),
  ),
  products(
    '實體商品兌換',
    '商品兌換',
    'point_redemptions',
    Icons.card_giftcard,
    Color(0xFFDBF2E8),
  );

  const MemberRewardTab(
    this.title,
    this.label,
    this.collection,
    this.icon,
    this.tint,
  );
  final String title, label, collection;
  final IconData icon;
  final Color tint;
}

class PlatformMemberRewardsPage extends StatelessWidget {
  const PlatformMemberRewardsPage({super.key, required this.initialTab});
  final MemberRewardTab initialTab;

  @override
  Widget build(BuildContext context) => MemberPlatformScope(
    child: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null || user.isAnonymous) {
          return Scaffold(
            appBar: AppBar(title: const Text('會員回饋')),
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                ),
                child: const Text('登入後查看會員回饋'),
              ),
            ),
          );
        }
        return DefaultTabController(
          key: ValueKey(user.uid),
          length: MemberRewardTab.values.length,
          initialIndex: initialTab.index,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('會員回饋'),
              bottom: TabBar(
                tabs: [
                  for (final tab in MemberRewardTab.values)
                    Tab(text: tab.label),
                ],
              ),
            ),
            body: DecoratedBox(
              decoration: MemberPlatformStyle.background,
              child: TabBarView(
                children: [
                  for (final tab in MemberRewardTab.values)
                    _RewardList(tab: tab, uid: user.uid),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _RewardList extends StatefulWidget {
  const _RewardList({required this.tab, required this.uid});
  final MemberRewardTab tab;
  final String uid;
  @override
  State<_RewardList> createState() => _RewardListState();
}

typedef _Reward = ({
  String shopId,
  String name,
  String status,
  String detail,
  int points,
  DateTime? deadline,
});

class _RewardListState extends State<_RewardList> {
  final _db = FirebaseFirestore.instance;
  final _names = <String, Future<String>>{};
  late var _stream = _query();
  late String _status = _filters[0];
  String? _shop;

  List<String> get _filters => switch (widget.tab) {
    MemberRewardTab.points => ['有點數', '全部店家'],
    MemberRewardTab.coupons => ['可使用', '已使用', '已過期', '其他'],
    MemberRewardTab.products => ['待領取', '已領取', '已失效'],
  };

  Stream<QuerySnapshot<Map<String, dynamic>>> _query() => _db
      .collectionGroup(widget.tab.collection)
      .where('userId', isEqualTo: widget.uid)
      .snapshots();

  Future<String> _shopName(String id) => _names.putIfAbsent(id, () async {
    try {
      final name = (await _db.collection('shops').doc(id).get())
          .data()?['name'];
      if (name is String && name.trim().isNotEmpty) return name;
    } on FirebaseException {
      // A shop may no longer be public while a member still owns its rewards.
    }
    return '店家 · $id';
  });

  _Reward _record(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final id = doc.reference.parent.parent!.id;
    final data = doc.data();
    switch (widget.tab) {
      case MemberRewardTab.points:
        final points = MemberPointModel.fromMap(
          shopId: id,
          userId: widget.uid,
          data: data,
        ).currentPoints;
        return (
          shopId: id,
          name: '',
          status: '',
          detail: '',
          points: points,
          deadline: null,
        );
      case MemberRewardTab.coupons:
        final c = MemberCouponModel.fromMap(id: doc.id, data: data);
        final status = c.isUsed
            ? '已使用'
            : c.isRevoked
            ? '其他'
            : c.isExpired
            ? '已過期'
            : c.canUseNow
            ? '可使用'
            : '其他';
        return (
          shopId: id,
          name: c.name,
          status: status,
          detail: c.description,
          points: 0,
          deadline: c.expireAt,
        );
      case MemberRewardTab.products:
        final p = PointRedemptionModel.fromMap(id: doc.id, data: data);
        final status = p.isPickedUp
            ? '已領取'
            : p.canPickup
            ? '待領取'
            : '已失效';
        return (
          shopId: id,
          name: p.rewardName,
          status: status,
          detail: p.fulfillmentNote,
          points: 0,
          deadline: p.expireAt,
        );
    }
  }

  void _openShop(String id, String name) {
    final page = switch (widget.tab) {
      MemberRewardTab.points => MemberPointDetailPage(
        shopId: id,
        shopName: name,
      ),
      MemberRewardTab.coupons => MemberCouponPage(shopId: id, shopName: name),
      MemberRewardTab.products => MemberPointRedemptionPage(
        shopId: id,
        shopName: name,
      ),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        final error = snapshot.error;
        final code = error is FirebaseException ? error.code : null;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('暫時無法讀取會員回饋'),
              if (code != null)
                Text(
                  '錯誤代碼 $code',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              TextButton(
                onPressed: () => setState(() => _stream = _query()),
                child: const Text('重試'),
              ),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }

      final records = snapshot.data!.docs.map(_record).toList();
      final shopIds = records.map((record) => record.shopId).toSet().toList()
        ..sort();
      final points = widget.tab == MemberRewardTab.points;
      final selectedShop = shopIds.contains(_shop) ? _shop : null;
      final visible =
          records
              .where(
                (record) =>
                    (selectedShop == null || selectedShop == record.shopId) &&
                    (points
                        ? _status != '有點數' || record.points > 0
                        : record.status == _status),
              )
              .toList()
            ..sort(
              (a, b) => points
                  ? b.points.compareTo(a.points)
                  : (a.deadline ?? DateTime(9999)).compareTo(
                      b.deadline ?? DateTime(9999),
                    ),
            );

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              MemberPlatformHeading(
                title: widget.tab.title,
                subtitle: points
                    ? '${records.where((r) => r.points > 0).map((r) => r.shopId).toSet().length} 家店有可用點數 · 各店點數限原店使用'
                    : '按發行店家查看與使用',
              ),
              if (!points && shopIds.length > 1)
                DropdownButton<String>(
                  value: selectedShop ?? '',
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: '', child: Text('全部店家')),
                    for (final id in shopIds)
                      DropdownMenuItem(
                        value: id,
                        child: FutureBuilder(
                          future: _shopName(id),
                          builder: (_, snap) => Text(
                            snap.data ?? '載入店家…',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() => _shop = id),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final filter in _filters)
                      ChoiceChip(
                        label: Text(filter),
                        selected: _status == filter,
                        onSelected: (_) => setState(() => _status = filter),
                      ),
                  ],
                ),
              ),
              if (visible.isEmpty)
                MemberEmptyState(
                  icon: widget.tab.icon,
                  title: '目前沒有符合條件的紀錄',
                  message: records.isEmpty ? '有回饋紀錄時會顯示在這裡。' : '可切換篩選條件查看其他紀錄。',
                ),
              for (final record in visible)
                FutureBuilder(
                  future: _shopName(record.shopId),
                  builder: (context, snap) {
                    final name = snap.data ?? '載入店家…';
                    final date = record.deadline;
                    final expiry = date == null
                        ? ''
                        : '\n${widget.tab == MemberRewardTab.products ? '領取期限' : '有效期限'} ${date.year}/${date.month}/${date.day}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: MemberLifestyleTile(
                        width: double.infinity,
                        theme: MemberPlatformStyle.home,
                        tint: widget.tab.tint,
                        icon: widget.tab.icon,
                        title: points ? name : record.name,
                        subtitle: points
                            ? ''
                            : '$name · ${record.status}$expiry',
                        attribution: points
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${record.points} 點',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ),
                              )
                            : null,
                        onTap: () => _openShop(record.shopId, snap.data ?? ''),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}
