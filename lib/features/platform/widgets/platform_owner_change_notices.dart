import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PlatformOwnerChangeNotices extends StatelessWidget {
  const PlatformOwnerChangeNotices({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('platform_shop_change_notices')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('店主資料異動通知尚未就緒，請確認功能發布與讀取權限。'),
          ),
        );
      }
      if (!snapshot.hasData) return const SizedBox.shrink();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final docs = snapshot.data!.docs;
      final unread = docs
          .where((d) => !(d.data()['readBy'] as List? ?? []).contains(uid))
          .toList();
      return Card(
        margin: const EdgeInsets.only(bottom: 18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                children: [
                  const Text(
                    '店主資料異動',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Chip(label: Text('最近 50 筆內 ${unread.length} 則未讀')),
                ],
              ),
              const Text('申請送出與社群異動會即時通知；重要資料須經平台核准才生效。'),
              if (unread.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text('目前沒有未讀異動。'),
                ),
              for (final doc in unread.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.notification_important_outlined,
                    color: Colors.deepOrange,
                  ),
                  title: Text(
                    '${doc.data()['shopName'] ?? doc.data()['shopId']} · ${doc.data()['kind'] == 'review' ? (doc.data()['stage'] == 'pending' ? '修改申請待審核' : '申請已核准生效') : '社群／顯示設定已修改'}',
                  ),
                  subtitle: Text(
                    (doc.data()['changes'] as List? ?? [])
                        .map((v) => v['label'])
                        .join('、'),
                  ),
                  trailing: TextButton(
                    child: const Text('查看'),
                    onPressed: () async {
                      final data = doc.data();
                      final mark = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            data['stage'] == 'pending'
                                ? '店主已送出申請，等待平台審核'
                                : '資料異動紀錄',
                          ),
                          content: SizedBox(
                            width: 480,
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('店家：${data['shopName']}'),
                                  Text('操作人：${data['actorUid']}'),
                                  if (data['createdAt'] is Timestamp)
                                    Text(
                                      '異動時間：${(data['createdAt'] as Timestamp).toDate().toLocal().toString().split('.').first}',
                                    ),
                                  for (final change in data['changes'] as List)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        '${change['label']}：${change['before']} → ${change['after']}',
                                      ),
                                    ),
                                  if (data['addressCertificationReset'] == true)
                                    const Text('地址異動已暫停舊認證及公開狀態。'),
                                ],
                              ),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('關閉'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('標記已讀'),
                            ),
                          ],
                        ),
                      );
                      if (mark == true) {
                        try {
                          await FirebaseFunctions.instanceFor(
                            region: 'asia-east1',
                          ).httpsCallable('markOwnerProfileNoticeRead').call({
                            'noticeId': doc.id,
                          });
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('標記未完成，請稍後重試。')),
                            );
                          }
                        }
                      }
                    },
                  ),
                ),
              if (unread.length > 5) const Text('先處理以上通知，標記已讀後會繼續顯示其他未讀異動。'),
            ],
          ),
        ),
      );
    },
  );
}
