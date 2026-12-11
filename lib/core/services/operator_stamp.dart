// 檔案名稱：lib/core/services/operator_stamp.dart
// 功能說明：店員操作紀錄寫入欄位：保留 UID 供內部追蹤，畫面用 email

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OperatorStamp {
  OperatorStamp._();

  static Future<Map<String, dynamic>> fields({required String shopId, String role = ''}) async {
    final User? user = FirebaseAuth.instance.currentUser;
    Map<String, dynamic>? member;
    if (user != null && shopId.isNotEmpty) {
      member = (await FirebaseFirestore.instance.collection('shop_members')
          .doc('${shopId}_${user.uid}').get()).data();
    }
    String name = '';
    for (final key in ['nickname', 'name', 'displayName', 'staffName']) {
      final value = (member?[key] ?? '').toString().trim();
      if (value.isNotEmpty) { name = value; break; }
    }
    return <String, dynamic>{
      'operatorUid': user?.uid ?? '',
      'operatorEmail': (user?.email ?? '').trim(),
      'operatorDisplayName': name.isNotEmpty ? name : (user?.displayName ?? '').trim(),
      'operatorRole': role,
      'operatedAt': FieldValue.serverTimestamp(),
    };
  }
}
