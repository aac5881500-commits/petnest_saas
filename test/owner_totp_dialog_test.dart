import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/widgets/totp_verification_dialog.dart';

class _Resolver implements MultiFactorResolver {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Factor implements MultiFactorInfo {
  @override
  String get uid => 'test-factor';
  @override
  String get factorId => 'totp';
  @override
  String? get displayName => '測試驗證器';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('窄螢幕驗證器對話框不溢出，未完成代碼不能通過', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TotpVerificationDialog(
            resolver: _Resolver(),
            factors: [_Factor()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('確認驗證'));
    await tester.pumpAndSettle();
    expect(find.text('請輸入六位驗證器代碼'), findsOneWidget);
    expect(find.text('驗證器雙重驗證'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('取消驗證不會回傳登入授權', (tester) async {
    Object? result = 'not-finished';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<UserCredential>(
                  context: context,
                  builder: (_) => TotpVerificationDialog(
                    resolver: _Resolver(),
                    factors: [_Factor()],
                  ),
                );
              },
              child: const Text('開啟'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('開啟'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('驗證器雙重驗證'), findsNothing);
  });
}
