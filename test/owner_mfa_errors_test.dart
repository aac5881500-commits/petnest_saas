import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/services/owner_mfa_errors.dart';
import 'package:petnest_saas/core/widgets/owner_mfa_dialog.dart';

class _PasswordProvider implements UserInfo {
  @override
  String get providerId => 'password';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _User implements User {
  @override
  String get uid => 'owner';
  @override
  String? get email => 'owner@example.test';
  @override
  List<UserInfo> get providerData => [_PasswordProvider()];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth implements FirebaseAuth {
  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw FirebaseAuthException(
    code: 'invalid-credential',
    message: 'private backend response must not be displayed',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('密碼登入失敗指向原登入方式與密碼', () {
    final text = ownerMfaErrorText(
      FirebaseAuthException(code: 'invalid-credential'),
      stage: 'first-factor',
    );
    expect(text, contains('登入驗證未通過'));
    expect(text, isNot(contains('first-factor')));
    expect(text, contains('登入驗證 · invalid-credential'));
    expect(text, isNot(contains('尚未完成 Identity Platform')));
  });
  test('同個 operation-not-allowed 依登入或驗證器階段給不同處理方式', () {
    final e = FirebaseAuthException(code: 'operation-not-allowed');
    expect(ownerMfaErrorText(e, stage: 'first-factor'), contains('尚未啟用此登入方式'));
    expect(
      ownerMfaErrorText(e, stage: 'totp-setup'),
      contains('Identity Platform／TOTP'),
    );
  });
  test('設定與計費阻擋不誤稱密碼錯誤', () {
    expect(
      ownerMfaErrorText(
        FirebaseAuthException(code: 'configuration-not-found'),
        stage: 'totp-setup',
      ),
      contains('Identity Platform／TOTP'),
    );
    expect(
      ownerMfaErrorText(
        FirebaseAuthException(code: 'billing-not-enabled'),
        stage: 'totp-setup',
      ),
      contains('計費或方案設定'),
    );
  });
  test('信箱與代碼錯誤有明確下一步', () {
    expect(
      ownerMfaErrorText(
        FirebaseAuthException(code: 'email-not-verified'),
        stage: 'totp-setup',
      ),
      contains('原註冊信箱驗證'),
    );
    final text = ownerMfaErrorText(
      FirebaseAuthException(code: 'invalid-verification-code'),
      stage: 'enrollment',
    );
    expect(text, contains('手機時間自動同步'));
    expect(text, contains('綁定驗證器'));
  });
  test('未知錯誤不輸出伺服器原訊息與敏感內容', () {
    final text = ownerMfaErrorText(
      FirebaseAuthException(
        code: 'internal-error',
        message: 'private-id-token secret-key credential',
      ),
      stage: 'totp-setup',
    );
    expect(text, contains('internal-error'));
    expect(text, isNot(contains('private-id-token')));
    expect(text, isNot(contains('secret-key')));
    expect(
      ownerMfaErrorText(
        FirebaseAuthException(code: 'bad code\nprivate'),
        stage: 'totp-setup',
      ),
      contains('unknown'),
    );
  });
  test('Firebase auth/ 前綴有正規化，網路錯誤不誤稱設定沒開', () {
    expect(
      ownerMfaErrorText(
        FirebaseAuthException(code: 'auth/network-request-failed'),
        stage: 'first-factor',
      ),
      contains('網路連線未完成'),
    );
  });
  testWidgets('實際視窗的密碼失敗顯示階段與代碼、清空密碼、不顯示原始回應', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OwnerMfaDialog(auth: _Auth(), owner: _User(), setupOnly: true),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'fixture-password');
    await tester.tap(find.text('繼續雙重驗證'));
    await tester.pumpAndSettle();
    expect(find.textContaining('登入驗證 · invalid-credential'), findsOneWidget);
    expect(find.textContaining('private backend response'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.text('設定／確認驗證器'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
