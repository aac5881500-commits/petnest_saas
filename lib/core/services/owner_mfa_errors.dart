import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

/// Display only an SDK error code, never its raw message, token or response.
String ownerMfaErrorText(Object error, {required String stage}) {
  final raw = switch (error) {
    FirebaseAuthException e => e.code,
    PlatformException e => e.code,
    _ => 'unknown',
  };
  final normalized = raw.replaceFirst(RegExp(r'^auth/'), '');
  final code = RegExp(r'^[a-z0-9-]{1,64}$').hasMatch(normalized)
      ? normalized
      : 'unknown';
  final message = switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => '登入驗證未通過，請確認原本的登入方式與密碼。',
    'user-mismatch' => '請使用同一個店主帳號驗證。',
    'email-not-verified' => '請先完成原註冊信箱驗證，再設定手機驗證器。',
    'operation-not-allowed' || 'configuration-not-found' =>
      stage == 'first-factor'
          ? '平台尚未啟用此登入方式，請聯絡平台。'
          : '平台尚未完成 Identity Platform／TOTP 設定，請聯絡平台啟用驗證器。',
    'billing-not-enabled' => 'Firebase 計費或方案設定尚未符合驗證器使用條件，請聯絡平台。',
    'unsupported-first-factor' =>
      '目前登入方式不支援原生雙重驗證，請使用帳號原本的密碼、Google 或 Apple 登入。',
    'unsupported-second-factor' ||
    'second-factor-required' => '此帳號的第二驗證方式尚不支援此流程，請聯絡平台。',
    'network-request-failed' => '網路連線未完成，請確認連線後重試。',
    'too-many-requests' => '驗證次數過多，請稍後再試。',
    'invalid-verification-code' ||
    'code-expired' => '驗證器代碼不正確或已過期，請確認手機時間自動同步並輸入最新六位代碼。',
    'user-cancelled' || 'popup-closed-by-user' => '已取消驗證，資料尚未修改。',
    'unimplemented' => '此裝置平台尚不支援驗證器，請使用支援的瀏覽器或手機 App。',
    _ => '暫時無法完成驗證，請將下方錯誤代碼提供給平台確認。',
  };
  final label = switch (stage) {
    'first-factor' => '登入驗證',
    'enrollment' => '綁定驗證器',
    _ => '驗證器設定',
  };
  return '$message\n$label · $code';
}
