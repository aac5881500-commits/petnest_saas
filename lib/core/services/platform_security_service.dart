import 'package:cloud_functions/cloud_functions.dart';
import '../models/platform_security_overview.dart';

class PlatformSecurityService {
  PlatformSecurityService._();
  static final instance = PlatformSecurityService._();
  Future<PlatformSecurityOverview> load(int hours) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'asia-east1')
          .httpsCallable('getPlatformSecurityOverview')
          .call(<String, dynamic>{'hours': hours});
      return PlatformSecurityOverview.fromMap(
        Map<String, dynamic>.from(result.data as Map),
      );
    } on FirebaseFunctionsException catch (error) {
      throw SecurityMonitorException(switch (error.code) {
        'not-found' || 'unimplemented' => '安全監測尚未啟用，請完成後端發布後再更新。',
        'permission-denied' || 'unauthenticated' => '無法取得安全紀錄，請確認平台權限及登入狀態。',
        _ => '暫時無法取得安全紀錄，請稍後重試。',
      });
    }
  }
}

class SecurityMonitorException implements Exception {
  const SecurityMonitorException(this.message);
  final String message;
  @override
  String toString() => message;
}
