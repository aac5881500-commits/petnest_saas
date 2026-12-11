part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageActions on AdminMemberDetailPage {
  Future<void> _toggleBlacklist(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final ref = FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId);

    final isBlacklisted =
        data['blacklisted'] == true || data['isBlocked'] == true;
    final user = FirebaseAuth.instance.currentUser;

    if (isBlacklisted) {
      await ref.set({
        'blacklisted': false,
        'isBlocked': false,
        'blacklistReason': FieldValue.delete(),
        'blacklistedAt': FieldValue.delete(),
        'blacklistRemovedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await FirebaseFirestore.instance.collection('action_logs').add({
        'type': 'member_blacklist_removed',
        'shopId': shopId,
        'targetUserId': userId,
        'targetUserName': data['name'] ?? '',
        'targetUserEmail': data['email'] ?? '',
        'operatorUid': user?.uid,
        'operatorEmail': user?.email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return;
    }

    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('加入黑名單原因'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: '例如：惡意取消、未付款、攻擊店員',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('確認加入'),
            ),
          ],
        );
      },
    );

    if (reason == null || reason.isEmpty) return;

    final tags = List<String>.from(data['tags'] ?? []);
    tags.remove('vip');

    await ref.set({
      'blacklisted': true,
      'isBlocked': true,
      'tags': tags,
      'blacklistReason': reason,
      'blacklistedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await FirebaseFirestore.instance.collection('action_logs').add({
      'type': 'member_blacklisted',
      'shopId': shopId,
      'targetUserId': userId,
      'targetUserName': data['name'] ?? '',
      'targetUserEmail': data['email'] ?? '',
      'operatorUid': user?.uid,
      'operatorEmail': user?.email,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _toggleVip(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final ref = FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId);

    final tags = List<String>.from(data['tags'] ?? []);
    final isVip = tags.contains('vip');
    final user = FirebaseAuth.instance.currentUser;

    final isBlacklisted =
        data['blacklisted'] == true || data['isBlocked'] == true;

    if (isBlacklisted && !isVip) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('黑名單會員不能設為常客')));
      return;
    }

    if (isVip) {
      tags.remove('vip');

      await ref.set({
        'tags': tags,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await FirebaseFirestore.instance.collection('action_logs').add({
        'type': 'member_vip_removed',
        'shopId': shopId,
        'targetUserId': userId,
        'targetUserName': data['name'] ?? '',
        'targetUserEmail': data['email'] ?? '',
        'operatorUid': user?.uid,
        'operatorEmail': user?.email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return;
    }

    tags.add('vip');

    await ref.set({
      'tags': tags,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await FirebaseFirestore.instance.collection('action_logs').add({
      'type': 'member_vip_added',
      'shopId': shopId,
      'targetUserId': userId,
      'targetUserName': data['name'] ?? '',
      'targetUserEmail': data['email'] ?? '',
      'operatorUid': user?.uid,
      'operatorEmail': user?.email,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _toggleArchive(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final isArchived = data['status'] == 'archived';
    final user = FirebaseAuth.instance.currentUser;

    await FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId)
        .set({
          'status': isArchived ? 'active' : 'archived',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    await FirebaseFirestore.instance.collection('action_logs').add({
      'type': isArchived ? 'member_unarchived' : 'member_archived',
      'shopId': shopId,
      'targetUserId': userId,
      'targetUserName': data['name'] ?? '',
      'targetUserEmail': data['email'] ?? '',
      'operatorUid': user?.uid,
      'operatorEmail': user?.email,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(isArchived ? '已解除封存' : '已封存會員')));
    }
  }

  Future<void> _deleteMember(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final memberName = (data['name'] ?? '此會員').toString();

    final source = (data['source'] ?? '').toString();

    if (source != 'admin') {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('店家會員不可刪除，只能刪除手動新增會員')));
      }
      return;
    }
    final bookingsSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('shopId', isEqualTo: shopId)
        .where('userId', isEqualTo: userId)
        .get();

    final bookings = bookingsSnapshot.docs;

    final blockedBookings = bookings.where((doc) {
      final status = (doc.data()['status'] ?? '').toString().trim();

      return status != 'cancelled';
    }).toList();

    if (blockedBookings.isNotEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('此會員仍有非取消訂單，不能刪除')));
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('確認刪除會員？'),
          content: Text('將刪除「$memberName」會員資料、寵物資料，以及此會員所有已取消訂單。\n\n此操作無法復原。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('確認刪除'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final user = FirebaseAuth.instance.currentUser;
    final batch = FirebaseFirestore.instance.batch();

    final memberRef = FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId);

    final petsSnapshot = await memberRef.collection('pets').get();

    for (final petDoc in petsSnapshot.docs) {
      batch.delete(petDoc.reference);
    }

    for (final bookingDoc in bookings) {
      final status = (bookingDoc.data()['status'] ?? '').toString().trim();
      if (status == 'cancelled') {
        batch.delete(bookingDoc.reference);
      }
    }

    batch.delete(memberRef);

    final logRef = FirebaseFirestore.instance.collection('action_logs').doc();

    batch.set(logRef, {
      'type': 'member_deleted',
      'shopId': shopId,
      'targetUserId': userId,
      'targetUserName': data['name'] ?? '',
      'targetUserEmail': data['email'] ?? '',
      'operatorUid': user?.uid,
      'operatorEmail': user?.email,
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      await batch.commit();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('刪除失敗：$e')));
      }
      return;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('會員已刪除')));

      Navigator.pop(context);
    }
  }
}
