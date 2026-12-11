part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageProfile on AdminMemberDetailPage {
  Widget _buildMemberReviewsEntry({required String memberName}) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('shopId', isEqualTo: shopId)
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final count = snapshot.data!.docs.length;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rate_rounded, color: Colors.amber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  count == 0 ? '這位會員尚未留下評價' : '這位會員共有 $count 筆評價',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              OutlinedButton(
                onPressed: count == 0
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminMemberReviewListPage(
                              shopId: shopId,
                              userId: userId,
                              memberName: memberName,
                            ),
                          ),
                        );
                      },
                child: const Text('查看評價'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPolicyRecord() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('shopId', isEqualTo: shopId)
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('條款紀錄讀取失敗：${snapshot.error}');
        }

        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final bookings = snapshot.data!.docs.toList();

        bookings.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;

          final aTime = aData['createdAt'];
          final bTime = bData['createdAt'];

          if (aTime is! Timestamp || bTime is! Timestamp) return 0;

          return bTime.compareTo(aTime);
        });

        Map<String, dynamic>? policyData;

        for (final doc in bookings) {
          final data = doc.data() as Map<String, dynamic>;

          if (data['policyAcceptedAt'] != null ||
              data['policyVersion'] != null ||
              data['policyTitle'] != null) {
            policyData = data;
            break;
          }
        }

        String text = '尚無條款同意紀錄。';

        if (policyData != null) {
          final title = (policyData['policyTitle'] ?? '入住須知').toString();
          final version = (policyData['policyVersion'] ?? '').toString();
          final acceptedAt = _formatTime(policyData['policyAcceptedAt']);

          text = '已同意 $title\n版本：v$version\n同意時間：$acceptedAt';
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(text),
        );
      },
    );
  }

  Widget _buildAdminNote() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final note = (data['adminNote1'] ?? '').toString();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(note.isEmpty ? '尚無店家備註' : note),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => _editAdminNote(context, note),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('編輯備註'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMemberProfile() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('會員資料讀取失敗：${snapshot.error}');
        }

        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

        final name = (data['name']?.toString().trim() ?? '').isEmpty
            ? '未填姓名'
            : data['name'].toString();

        final phone = (data['phone']?.toString().trim() ?? '').isEmpty
            ? '未填電話'
            : data['phone'].toString();

        final email = (data['email']?.toString().trim() ?? '').isEmpty
            ? '無Email'
            : data['email'].toString();

        final source = data['source']?.toString() == 'admin' ? 'admin' : 'app';
        final sourceLabel = source == 'admin' ? '手動新增' : '店家會員';
        final sourceColor = source == 'admin' ? Colors.purple : Colors.blue;

        final tags = List<String>.from(data['tags'] ?? []);
        final isVip = tags.contains('vip');

        final isBlocked =
            data['blacklisted'] == true || data['isBlocked'] == true;

        final petCount = data['petCount'] ?? 0;
        final bookingCount = data['bookingCount'] ?? 0;
        final addressText = (data['address'] ?? '').toString().trim();
        final emergencyContact = data['emergencyContact'] is Map
            ? Map<String, dynamic>.from(data['emergencyContact'])
            : <String, dynamic>{};

        final emergencyName = (emergencyContact['name'] ?? '')
            .toString()
            .trim();
        final emergencyPhone = (emergencyContact['phone'] ?? '')
            .toString()
            .trim();
        final emergencyRelation = (emergencyContact['relation'] ?? '')
            .toString()
            .trim();
        final emergencyAddress = (emergencyContact['address'] ?? '')
            .toString()
            .trim();
        final lastAt = data['lastBookingAt'];
        String lastText = '';
        if (lastAt is Timestamp) {
          final DateTime d = lastAt.toDate();
          lastText = '${d.year}/${d.month}/${d.day}';
        }
        final int points = (data['points'] is num)
            ? (data['points'] as num).toInt()
            : int.tryParse((data['points'] ?? '0').toString()) ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminMemberDirectoryStyle.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShopMemberLiveAvatar(
                    shopId: shopId,
                    userId: userId,
                    name: name,
                    size: 72,
                    member: data,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            adminMemberSmallBadge(sourceLabel, sourceColor),
                            if (isBlocked)
                              adminMemberSmallBadge('黑名單', Colors.red),
                            adminMemberSmallBadge(
                              isVip ? '常客' : '一般會員',
                              isVip ? Colors.amber : Colors.grey,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              if (phone != '未填電話') Text('電話：$phone'),
              if (email != '無Email') ...[
                const SizedBox(height: 6),
                Text('Email：$email'),
              ],
              if (addressText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('地址：$addressText'),
              ],
              if (emergencyName.isNotEmpty || emergencyPhone.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '緊急聯絡人：${emergencyName.isEmpty ? '' : emergencyName}'
                  '${emergencyRelation.isEmpty ? '' : '（$emergencyRelation）'}'
                  '${emergencyPhone.isEmpty ? '' : '｜$emergencyPhone'}',
                ),
              ],
              if (emergencyAddress.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('緊急聯絡人地址：$emergencyAddress'),
              ],
              if (lastText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('最後預約：$lastText'),
              ],

              const SizedBox(height: 16),
              if (source == 'admin' && phone != '未填電話') ...[
                _buildSamePhoneMemberHint(phone),
                const SizedBox(height: 12),
              ],

              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text('寵物 $petCount'),
                  Text('訂單 $bookingCount'),
                  Text('點數 $points'),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (source == 'app')
                    OutlinedButton.icon(
                      onPressed: () => _toggleBlacklist(context, data),
                      icon: Icon(
                        isBlocked ? Icons.lock_open : Icons.block,
                        color: isBlocked ? Colors.green : Colors.red,
                      ),
                      label: Text(isBlocked ? '解除黑名單' : '加入黑名單'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _showIssueCouponDialog(context),
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('發放優惠券'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _toggleVip(context, data),
                    icon: Icon(isVip ? Icons.star_border : Icons.star),
                    label: Text(isVip ? '取消常客' : '設為常客'),
                  ),
                  if (source == 'admin')
                    OutlinedButton.icon(
                      onPressed: () => _editManualMember(context, data),
                      icon: const Icon(Icons.edit),
                      label: const Text('編輯會員資料'),
                    ),
                  if (source == 'admin')
                    OutlinedButton.icon(
                      onPressed: () => _toggleArchive(context, data),
                      icon: Icon(
                        data['status'] == 'archived'
                            ? Icons.unarchive
                            : Icons.archive_outlined,
                      ),
                      label: Text(
                        data['status'] == 'archived' ? '解除封存' : '封存會員',
                      ),
                    ),
                  if (source == 'admin')
                    OutlinedButton.icon(
                      onPressed: () => _deleteMember(context, data),
                      icon: const Icon(Icons.delete_forever, color: Colors.red),
                      label: const Text('刪除會員'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSamePhoneMemberHint(String phone) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .where('phone', isEqualTo: phone)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        final matches = snapshot.data!.docs.where((doc) {
          if (doc.id == userId) return false;

          final data = doc.data() as Map<String, dynamic>;
          return data['source'] == 'app';
        }).toList();

        if (matches.isEmpty) return const SizedBox();

        final targetDoc = matches.first;
        final targetData = targetDoc.data() as Map<String, dynamic>;
        final targetName = (targetData['name'] ?? '未命名會員').toString();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '偵測到同電話的店家會員：$targetName',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '之後可將此手動會員的訂單合併到店家會員。',
                style: TextStyle(color: Colors.brown),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (dialogContext) {
                      return AlertDialog(
                        title: const Text('合併訂單確認'),
                        content: Text(
                          '之後會把此手動會員的訂單合併到「$targetName」。\n\n'
                          '這一步目前先確認畫面，尚未真的執行合併。',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('取消'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('知道了'),
                          ),
                        ],
                      );
                    },
                  );
                },
                icon: const Icon(Icons.merge_type),
                label: const Text('合併訂單'),
              ),
            ],
          ),
        );
      },
    );
  }
}
