import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/widgets/member_avatar.dart';
import 'admin_member_search_section.dart';

class AdminSelectedMemberCard extends StatelessWidget {
  const AdminSelectedMemberCard({
    super.key,
    required this.member,
    this.shopId = '',
    this.onChangeMember,
    this.theme,
  });
  final Map<String, dynamic> member;
  final String shopId;
  final VoidCallback? onChangeMember;
  final HomeThemeModel? theme;
  @override
  Widget build(BuildContext context) {
    final home = theme ?? HomeThemeModel.modernDefault;
    final primary = home.primaryColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(primary.withValues(alpha: .06), home.cardColor),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, size: 18, color: primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '已選會員',
                  style: TextStyle(color: primary, fontWeight: FontWeight.w700),
                ),
              ),
              if (onChangeMember != null)
                TextButton(
                  onPressed: onChangeMember,
                  style: TextButton.styleFrom(foregroundColor: primary),
                  child: const Text('更換會員'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ShopMemberLiveAvatar(
                shopId: shopId.isNotEmpty
                    ? shopId
                    : (member['shopId'] ?? '').toString(),
                userId: (member['userId'] ?? '').toString(),
                name: (member['name'] ?? '會員').toString(),
                size: 46,
                member: member,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          (member['name'] ?? '未填姓名').toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: home.textColor,
                          ),
                        ),
                        MemberKindBadge(member: member, theme: home),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (member['phone'] ?? '未填電話').toString(),
                      style: TextStyle(
                        color: home.textColor.withValues(alpha: .7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
