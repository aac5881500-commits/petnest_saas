import 'package:cloud_functions/cloud_functions.dart';

class LinePayService {
  static Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'asia-east1')
          .httpsCallable(
            name,
            options: HttpsCallableOptions(
              timeout: const Duration(seconds: 120),
            ),
          )
          .call(data);
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (error) {
      throw Exception(error.message ?? 'LINE Pay 服務暫時無法使用。');
    }
  }
}
