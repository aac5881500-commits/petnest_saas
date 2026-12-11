import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/services/account_security_service.dart';
import 'package:petnest_saas/features/auth/widgets/account_security_gate.dart';

void main() {
  test('手機與電腦分組涵蓋原生與網頁使用的平台', () {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      expect(AccountSecurityService.deviceGroup(platform: platform), 'phone');
    }
    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
      TargetPlatform.fuchsia,
    ]) {
      expect(
        AccountSecurityService.deviceGroup(platform: platform),
        'computer',
      );
    }
  });

  testWidgets('窄螢幕鎖定頁可捲動且在寄信前阻擋無效信箱', (tester) async {
    tester.view.resetPhysicalSize();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: const AccountRecoveryPage(locked: true),
        ),
      ),
    );
    expect(find.text('帳號已鎖定'), findsOneWidget);
    await tester.ensureVisible(find.text('寄送解鎖驗證碼'));
    await tester.tap(find.text('寄送解鎖驗證碼'));
    await tester.pump();
    expect(find.text('請輸入有效的註冊信箱。'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bad-email');
    await tester.tap(find.text('寄送解鎖驗證碼'));
    await tester.pump();
    expect(find.text('請輸入有效的註冊信箱。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
