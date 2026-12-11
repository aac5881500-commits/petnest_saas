import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OwnerProfileChangeService {
  OwnerProfileChangeService._();
  static final instance = OwnerProfileChangeService._();
  bool _busy = false;
  Future<bool> save(
    BuildContext context, {
    required String shopId,
    required String kind,
    required Map<String, dynamic> updates,
    String? requestType,
    String? reason,
  }) async {
    if (_busy) throw StateError('已有申請或儲存進行中');
    final owner = FirebaseAuth.instance.currentUser;
    if (owner == null) throw StateError('請先登入店主帳號');
    _busy = true;
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'asia-east1');
      final requestId = FirebaseFirestore.instance.collection('_ids').doc().id;
      final result = await functions
          .httpsCallable('prepareOwnerProfileChange')
          .call({
            'shopId': shopId,
            'kind': kind,
            'updates': updates,
            'requestType': ?requestType,
            'reason': ?reason,
            'requestId': requestId,
          });
      final pending = Map<String, dynamic>.from(result.data as Map);
      if (pending['unchanged'] == true) return true;
      if (!context.mounted) return false;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(kind == 'review' ? '確認修改申請' : '確認本次修改'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final raw in pending['changes'] as List)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${raw['label']}：${raw['before']} → ${raw['after']}',
                      ),
                    ),
                  Text(
                    kind == 'review'
                        ? '送交平台審核，核准前維持原資料。'
                        : '儲存後立即更新，平台會同步收到異動通知。',
                  ),
                  if (updates.keys.any(
                    ['city', 'district', 'address'].contains,
                  ))
                    const Text('已認證店家變更地址時，舊地址認證與公開狀態會暫停，需重新確認。'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(kind == 'review' ? '確認送出申請' : '確認儲存'),
            ),
          ],
        ),
      );
      if (accepted != true || !context.mounted) return false;
      if (FirebaseAuth.instance.currentUser?.uid != owner.uid) {
        throw StateError('登入身分已變更，請重新開啟表單');
      }
      await functions.httpsCallable('confirmOwnerProfileChange').call({
        'challengeId': pending['challengeId'],
      });
      return true;
    } on FirebaseFunctionsException catch (error) {
      throw StateError(switch (error.code) {
        'permission-denied' => '目前沒有店主操作權限，資料尚未修改。',
        'already-exists' => '此項目已有待審或補件申請，請先處理原申請。',
        'invalid-argument' => '申請內容不完整或格式不正確，請確認後重試。',
        'aborted' => '資料已被更新，請重新載入後確認。',
        'not-found' => '此安全修改功能尚未發布，請聯絡平台。',
        'deadline-exceeded' => '確認逾時，請重新開啟表單。',
        _ => '無法儲存修改，請重新載入後確認；不要重複送出相同操作。',
      });
    } finally {
      _busy = false;
    }
  }
}
