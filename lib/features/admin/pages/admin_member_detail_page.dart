import '../widgets/admin_member_directory_layout.dart';
import 'package:petnest_saas/core/models/pet_profile_catalog.dart';
import 'package:petnest_saas/features/pet/widgets/pet_catalog_field.dart';
import 'package:petnest_saas/core/models/pet_species.dart';
import 'package:petnest_saas/core/models/pet_snapshot.dart';
import 'package:petnest_saas/features/shop/pages/campaigns/campaign_entry_button.dart';
// 檔案名稱：lib/features/admin/pages/admin_member_detail_page.dart
// 功能說明：後台會員詳細頁（改為 shops/{shopId}/members 為主資料來源）

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_pet_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_member_booking_card.dart';
import 'package:petnest_saas/features/admin/widgets/admin_member_detail_badges.dart';
import 'package:petnest_saas/core/widgets/member_avatar.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petnest_saas/features/admin/pages/admin_member_review_list_page.dart';
import 'package:petnest_saas/core/models/coupon_template_model.dart';
import 'package:petnest_saas/core/services/coupon_template_service.dart';
import 'package:petnest_saas/core/services/member_coupon_service.dart';
import 'package:petnest_saas/core/models/member_coupon_model.dart';
import 'package:petnest_saas/core/models/member_point_model.dart';
import 'package:petnest_saas/core/services/member_point_service.dart';
import 'package:petnest_saas/core/models/member_point_log_model.dart';
import 'package:petnest_saas/core/models/point_redemption_model.dart';
import 'package:petnest_saas/core/services/point_redemption_service.dart';
import 'package:petnest_saas/core/widgets/point_module_visibility.dart';
import 'package:petnest_saas/core/services/operator_display.dart';

// Feature sections retain the original library and private state.
part 'admin_member_detail_page_helpers_profile.dart';
part 'admin_member_detail_page_helpers_editing.dart';
part 'admin_member_detail_page_helpers_pets.dart';
part 'admin_member_detail_page_helpers_points.dart';
part 'admin_member_detail_page_helpers_actions.dart';
part 'admin_member_detail_page_helpers_coupons.dart';
part 'admin_member_detail_page_helpers_redemptions.dart';
part 'admin_member_detail_page_helpers_formatting.dart';

class AdminMemberDetailPage extends StatelessWidget {
  const AdminMemberDetailPage({
    super.key,
    required this.userId,
    required this.shopId,
  });

  final String userId;
  final String shopId;

  @override
  Widget build(BuildContext context) {
    return ShopFrontendThemeScope(
      applyMaterial: false,
      shopId: shopId,
      builder: (BuildContext context) {
        return Scaffold(
          appBar: AppBar(title: const Text('會員詳細')),
          backgroundColor: AdminMemberDirectoryStyle.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminMemberDetailWorkspace(
                  overview: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMemberProfile(),
                      CampaignEntryButton(shopId: shopId, memberId: userId),
                    ],
                  ),
                  sections: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PointModuleVisibility(
                          shopId: shopId,
                          enabledChild: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMemberPointSection(),
                              const SizedBox(height: 8),
                              _buildMemberPointLogs(),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          icon: Icons.pets,
                          color: AdminMemberDirectoryStyle.primary,
                          title: '寵物資料',
                        ),
                        _buildMemberPets(),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          icon: Icons.note_alt_outlined,
                          color: AdminMemberDirectoryStyle.primary,
                          title: '店家備註',
                        ),
                        _buildAdminNote(),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          icon: Icons.card_giftcard,
                          color: AdminMemberDirectoryStyle.primary,
                          title: '會員優惠券',
                        ),
                        _buildMemberCoupons(),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PointModuleVisibility(
                          shopId: shopId,
                          enabledChild: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 20),

                              _sectionTitle(
                                icon: Icons.inventory_2_outlined,
                                color: Colors.brown,
                                title: '實體商品兌換',
                              ),

                              _buildMemberRedemptions(),

                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          icon: Icons.description_outlined,
                          color: AdminMemberDirectoryStyle.primary,
                          title: '條款同意紀錄',
                        ),
                        _buildPolicyRecord(),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          icon: Icons.star_rate_rounded,
                          color: AdminMemberDirectoryStyle.primary,
                          title: '我的評價',
                        ),
                        _buildMemberReviewsEntry(memberName: '會員'),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: false,
                            leading: const Icon(
                              Icons.receipt_long,
                              color: Colors.blue,
                            ),
                            title: const Text(
                              '訂單紀錄',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              12,
                              0,
                              12,
                              12,
                            ),
                            children: [
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('bookings')
                                    .where('shopId', isEqualTo: shopId)
                                    .where('userId', isEqualTo: userId)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasError) {
                                    return Text('訂單讀取失敗：${snapshot.error}');
                                  }

                                  if (!snapshot.hasData) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  final bookings = snapshot.data!.docs.toList();

                                  if (bookings.isEmpty) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Text('無訂單'),
                                    );
                                  }

                                  return Column(
                                    children: bookings.map((doc) {
                                      final data =
                                          doc.data() as Map<String, dynamic>;

                                      return AdminMemberBookingCard(
                                        bookingId: doc.id,
                                        data: data,
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: false,
                            leading: const Icon(
                              Icons.history,
                              color: Colors.purple,
                            ),
                            title: const Text(
                              '操作紀錄',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              12,
                              0,
                              12,
                              12,
                            ),
                            children: [
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('action_logs')
                                    .where('shopId', isEqualTo: shopId)
                                    .where('targetUserId', isEqualTo: userId)
                                    .limit(20)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasError) {
                                    return Text('操作紀錄讀取失敗：${snapshot.error}');
                                  }

                                  if (!snapshot.hasData) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  final logs = snapshot.data!.docs.toList();

                                  logs.sort((a, b) {
                                    final aData =
                                        a.data() as Map<String, dynamic>;
                                    final bData =
                                        b.data() as Map<String, dynamic>;

                                    final aTime = aData['createdAt'];
                                    final bTime = bData['createdAt'];

                                    if (aTime is! Timestamp ||
                                        bTime is! Timestamp) {
                                      return 0;
                                    }

                                    return bTime.compareTo(aTime);
                                  });

                                  if (logs.isEmpty) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Text('尚無操作紀錄'),
                                    );
                                  }

                                  return Column(
                                    children: logs.map((doc) {
                                      final data =
                                          doc.data() as Map<String, dynamic>;

                                      return Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _logTitle(data['type']),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            OperatorActorLabel(
                                              shopId: shopId,
                                              log: data,
                                              prefix: '操作人：',
                                            ),
                                            if ((data['reason'] ?? '')
                                                .toString()
                                                .isNotEmpty)
                                              Text('原因：${data['reason']}'),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatTime(data['createdAt']),
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
