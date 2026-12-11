import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:petnest_saas/core/theme/petnest_app_theme.dart';
import 'home_diary_reference_test.dart' as fixture;
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/navigation/shop_main_tab_route.dart';
import 'package:petnest_saas/core/services/member_identity.dart';
import 'package:petnest_saas/features/member/pages/member_page.dart';
import 'package:petnest_saas/features/member/widgets/member_sign_in_prompt.dart';
import 'package:petnest_saas/features/platform/widgets/platform_policy_gate.dart';

class TestUser extends Fake implements User {
  TestUser(this.uid, this.isAnonymous);
  @override
  final String uid;
  @override
  final bool isAnonymous;
}

void main() {
  for (final fromTab in [false, true]) {
    testWidgets('platform member returns to original shop fromTab=$fromTab', (
      tester,
    ) async {
      final output = Platform.environment['STOREFRONT_CAPTURE_DIR'];
      final capture = GlobalKey();
      final base = PetNestAppTheme.build();
      final platform = base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: 'NotoSansTC'),
        appBarTheme: base.appBarTheme.copyWith(
          titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
            fontFamily: 'NotoSansTC',
          ),
        ),
      );
      if (fromTab && output != null) {
        await tester.binding.setSurfaceSize(const Size(390, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await fixture.loadFonts();
      }
      final shop = ThemeData(colorSchemeSeed: Colors.orange);
      void openMember(BuildContext context) => ShopMainTabRoute.openMember(
        context,
        (_) => const MemberPage(
          fromStorefront: true,
          shopId: 'store-1',
          shopName: '海邊貓旅',
          authChanges: Stream<User?>.empty(),
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: capture,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: platform,
            home: Builder(
              builder: (homeContext) => Theme(
                data: shop,
                child: Scaffold(
                  body: TextButton(
                    child: const Text('原店首頁'),
                    onPressed: () => fromTab
                        ? Navigator.of(homeContext).push(
                            MaterialPageRoute<void>(
                              settings: RouteSettings(
                                name: ShopMainTabRoute.nameFor('rooms'),
                              ),
                              builder: (tabContext) => Theme(
                                data: shop,
                                child: Scaffold(
                                  body: TextButton(
                                    child: const Text('房型頁的會員入口'),
                                    onPressed: () => openMember(tabContext),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : openMember(homeContext),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('原店首頁'));
      await tester.pumpAndSettle();
      if (fromTab) {
        await tester.tap(find.text('房型頁的會員入口'));
        await tester.pumpAndSettle();
      }
      expect(find.text('PetNest 會員中心'), findsOneWidget);
      final back = find.text('回到 海邊貓旅');
      expect(
        Theme.of(tester.element(back)).colorScheme.primary,
        platform.colorScheme.primary,
      );
      if (fromTab && output != null) {
        await tester.runAsync(() async {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(output).create(recursive: true);
          await File(
            '$output/member.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('原店首頁'), findsOneWidget);
      expect(find.text('房型頁的會員入口'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('anonymous identities are visitors rather than registered members', () {
    expect(isRegisteredMember(null), false);
    expect(isRegisteredMember(TestUser('guest', true)), false);
    expect(isRegisteredMember(TestUser('member', false)), true);
  });
  testWidgets('guest member center shows login without loading member data', (
    tester,
  ) async {
    for (final user in <User?>[null, TestUser('guest', true)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MemberPage(
            key: UniqueKey(),
            shopId: 'SHOP0018',
            authChanges: const Stream<User?>.empty(),
            initialUser: user,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('登入／註冊'), findsOneWidget);
      expect(find.text('尚未填寫姓名'), findsNothing);
      expect(find.text('申請刪除帳號'), findsNothing);
      expect(find.text('新增寵物'), findsNothing);
    }
  });
  testWidgets('visitor does not read or write member policy acceptance', (
    tester,
  ) async {
    var reads = 0, writes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PlatformPolicyGate(
          authChanges: const Stream<User?>.empty(),
          initialUser: TestUser('guest', true),
          checkAcceptance: (_) async {
            reads++;
            return false;
          },
          acceptPolicy: () async {
            writes++;
          },
          child: const Text('店家瀏覽'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('店家瀏覽'), findsOneWidget);
    expect(reads, 0);
    expect(writes, 0);
  });
  testWidgets('formal login starts consent and logout removes it', (
    tester,
  ) async {
    final users = StreamController<User?>();
    addTearDown(users.close);
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PlatformPolicyGate(
          authChanges: users.stream,
          initialUser: TestUser('guest', true),
          checkAcceptance: (_) async {
            reads++;
            return false;
          },
          consentBuilder: (_) => const Text('會員條款確認'),
          child: const Text('店家瀏覽'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reads, 0);
    users.add(TestUser('member', false));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('會員條款確認'), findsOneWidget);
    users.add(null);
    await tester.pumpAndSettle();
    expect(find.text('店家瀏覽'), findsOneWidget);
    expect(find.text('會員條款確認'), findsNothing);
  });
  testWidgets('late member check cannot force terms onto a guest', (
    tester,
  ) async {
    final users = StreamController<User?>();
    addTearDown(users.close);
    final result = Completer<bool>();
    await tester.pumpWidget(
      MaterialApp(
        home: PlatformPolicyGate(
          authChanges: users.stream,
          initialUser: TestUser('member', false),
          checkAcceptance: (_) => result.future,
          consentBuilder: (_) => const Text('會員條款確認'),
          child: const Text('店家瀏覽'),
        ),
      ),
    );
    await tester.pump();
    users.add(TestUser('guest', true));
    await tester.pumpAndSettle();
    result.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('店家瀏覽'), findsOneWidget);
    expect(find.text('會員條款確認'), findsNothing);
  });
  testWidgets('login action is explicit and does not happen during browsing', (
    tester,
  ) async {
    var logins = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MemberSignInPrompt(shopId: 'SHOP0018', onLogin: () => logins++),
      ),
    );
    await tester.pumpAndSettle();
    expect(logins, 0);
    await tester.tap(find.text('登入／註冊'));
    await tester.pumpAndSettle();
    expect(logins, 1);
  });
}
