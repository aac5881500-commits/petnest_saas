import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/services/shop_member_kind.dart';
import 'package:petnest_saas/core/widgets/member_avatar.dart';

class AdminMemberSearchSection extends StatelessWidget {
  const AdminMemberSearchSection({
    super.key,
    required this.shopId,
    required this.keyword,
    required this.onSelectMember,
    this.theme,
  });
  final String keyword, shopId;
  final HomeThemeModel? theme;
  final void Function(String userId, Map<String, dynamic> data) onSelectMember;

  static String normalizePhone(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '');
  static bool eligible(Map<String, dynamic> data) =>
      data['status'] != 'merged' &&
      data['isMerged'] != true &&
      data['status'] != 'archived' &&
      data['isArchived'] != true;

  @override
  Widget build(BuildContext context) {
    final home = theme ?? HomeThemeModel.modernDefault;
    final word = keyword.trim().toLowerCase();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('會員資料暫時無法載入，請稍後再試。');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final members = snapshot.data!.docs
            .where((d) => eligible(d.data()))
            .toList();
        if (word.isNotEmpty) {
          final phoneWord = normalizePhone(word);
          final matches = members
              .where((d) {
                final data = d.data();
                return (data['name'] ?? '').toString().toLowerCase().contains(
                      word,
                    ) ||
                    (phoneWord.isNotEmpty &&
                        normalizePhone(
                          (data['phone'] ?? '').toString(),
                        ).contains(phoneWord));
              })
              .take(20)
              .toList();
          return _list(
            context,
            home,
            '搜尋結果',
            matches,
            empty: '找不到符合的會員，可修改關鍵字或建立無 APP 客人資料。',
          );
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('bookings')
              .where('shopId', isEqualTo: shopId)
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
          builder: (context, bookings) {
            if (!bookings.hasData && !bookings.hasError) {
              return const Center(child: CircularProgressIndicator());
            }
            if (bookings.hasError) {
              return _list(
                context,
                home,
                '店內會員',
                members.take(5).toList(),
                note: '最近訂單暫時無法載入，仍可搜尋或選擇會員。',
                empty: '目前沒有會員，可先建立無 APP 客人資料。',
              );
            }
            final byId = {for (final m in members) m.id: m};
            final seen = <String>{};
            final recent = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            for (final booking in bookings.data!.docs) {
              final id = (booking.data()['userId'] ?? '').toString();
              if (byId.containsKey(id) && seen.add(id)) recent.add(byId[id]!);
              if (recent.length == 5) break;
            }
            return _list(
              context,
              home,
              recent.isEmpty ? '店內會員' : '最近下單的會員',
              recent.isEmpty ? members.take(5).toList() : recent,
              note: '輸入姓名或電話，即可搜尋其他會員。',
              empty: '目前沒有會員，可先建立無 APP 客人資料。',
            );
          },
        );
      },
    );
  }

  Widget _list(
    BuildContext context,
    HomeThemeModel home,
    String title,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> members, {
    required String empty,
    String? note,
  }) {
    final primary = home.primaryColor;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: home.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: home.cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: home.textColor,
                  ),
                ),
              ),
              Text(
                '${members.length} 位',
                style: TextStyle(
                  fontSize: 12,
                  color: home.textColor.withValues(alpha: .6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (members.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(empty),
            ),
          for (final member in members)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: home.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: home.cardBorderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  leading: ShopMemberLiveAvatar(
                    shopId: shopId,
                    userId: member.id,
                    name: (member.data()['name'] ?? '會員').toString(),
                    size: 44,
                    member: member.data(),
                  ),
                  title: Text(
                    (member.data()['name'] ?? '未填姓名').toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: home.textColor,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (member.data()['phone'] ?? '未填電話').toString(),
                        style: TextStyle(
                          color: home.textColor.withValues(alpha: .7),
                        ),
                      ),
                      const SizedBox(height: 5),
                      MemberKindBadge(member: member.data(), theme: home),
                    ],
                  ),
                  trailing: Icon(Icons.chevron_right, color: primary),
                  onTap: () => onSelectMember(member.id, member.data()),
                ),
              ),
            ),
          if (note != null)
            Text(
              note,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: home.textColor.withValues(alpha: .6),
              ),
            ),
        ],
      ),
    );
  }
}

class MemberKindBadge extends StatelessWidget {
  const MemberKindBadge({super.key, required this.member, required this.theme});
  final Map<String, dynamic> member;
  final HomeThemeModel theme;
  @override
  Widget build(BuildContext context) {
    final manual = ShopMemberKind.isManualMember(member);
    final color = manual
        ? theme.textColor.withValues(alpha: .65)
        : theme.primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        manual ? '無 APP 客人' : 'APP 會員',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
