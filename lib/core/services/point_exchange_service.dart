import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// 點數、優惠券、領取憑證與庫存由後端同筆交易處理。
class PointExchangeService {
  PointExchangeService._();
  static final PointExchangeService instance = PointExchangeService._();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<int> streamMemberExchangedCount({
    required String shopId,
    required String rewardId,
    required String userId,
  }) {
    if (shopId.trim().isEmpty ||
        rewardId.trim().isEmpty ||
        userId.trim().isEmpty) {
      return Stream<int>.value(0);
    }
    return _firestore
        .collection('shops')
        .doc(shopId.trim())
        .collection('point_rewards')
        .doc(rewardId.trim())
        .collection('member_exchanges')
        .doc(userId.trim())
        .snapshots()
        .map(
          (snapshot) =>
              (snapshot.data()?['exchangedCount'] as num?)?.toInt() ?? 0,
        );
  }

  Future<String> exchangeReward({
    required String shopId,
    required String rewardId,
  }) async {
    if (shopId.trim().isEmpty || rewardId.trim().isEmpty) {
      throw ArgumentError('缺少店家或兌換商品 ID');
    }
    if (FirebaseAuth.instance.currentUser == null) throw StateError('請先登入會員帳號');
    final requestId = _firestore.collection('_ids').doc().id;
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'asia-east1')
          .httpsCallable('exchangePointReward')
          .call(<String, dynamic>{
            'shopId': shopId.trim(),
            'rewardId': rewardId.trim(),
            'requestId': requestId,
          });
      final data = Map<String, dynamic>.from(result.data as Map);
      return (data['couponId'] ?? data['redemptionId']).toString();
    } on FirebaseFunctionsException catch (error) {
      throw StateError(error.message ?? '無法完成點數兌換');
    }
  }
}
