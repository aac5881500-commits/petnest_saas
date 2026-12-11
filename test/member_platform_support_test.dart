import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/member/widgets/member_support_links.dart';
import 'package:petnest_saas/features/member/pages/member_contact_platform_page.dart';
import 'package:petnest_saas/features/support/contact_case_labels.dart';

void main() {
  test('會員與店主訊息分別以自己的身分靠右', () {
    expect(
      contactBubbleIsMine(
        platformViewer: false,
        memberViewer: true,
        senderType: 'member',
      ),
      isTrue,
    );
    expect(
      contactBubbleIsMine(
        platformViewer: false,
        memberViewer: true,
        senderType: 'shop_owner',
      ),
      isFalse,
    );
    expect(
      contactBubbleIsMine(
        platformViewer: true,
        memberViewer: true,
        senderType: 'member',
      ),
      isFalse,
    );
    expect(
      contactBubbleIsMine(platformViewer: false, senderType: 'shop_owner'),
      isTrue,
    );
  });
  testWidgets('會員支援兩個入口獨立並支援窄螢幕', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var contact = 0, home = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              MemberSupportLinks(
                shopId: 'shop',
                onContact: () => contact++,
                onHome: () => home++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('聯絡平台'));
    await tester.tap(find.text('回平台首頁'));
    expect(contact, 1);
    expect(home, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('客戶四類支援卡片各自傳遞分類', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              MemberContactCategoryCards(
                onSelected: (value) => selected = value,
              ),
            ],
          ),
        ),
      ),
    );
    for (final category in memberContactCategories) {
      final target = find.byKey(ValueKey('member-contact-$category'));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      expect(selected, category);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('會員表單必填驗證擋下空白案件，保留草稿並提醒離開', (tester) async {
    tester.view.physicalSize = const Size(500, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const MemberContactCreatePage(
                    shopId: 'shop',
                    category: '異常回報',
                  ),
                ),
              ),
              child: const Text('開啟表單'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('開啟表單'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('送出給平台'));
    await tester.pumpAndSettle();
    expect(find.text('標題至少 3 個字'), findsOneWidget);
    expect(find.text('內容至少 10 個字'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('member-contact-title')),
      '畫面顯示錯誤',
    );
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('離開尚未送出的案件？'), findsOneWidget);
    await tester.tap(find.text('繼續填寫'));
    await tester.pumpAndSettle();
    expect(find.text('畫面顯示錯誤'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('店家平台選單可看見回平台首頁', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(appBar: null, body: CustomerPlatformMenu()),
      ),
    );
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('回平台首頁'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
