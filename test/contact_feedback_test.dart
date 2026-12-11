import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/pages/shop_contact_platform_page.dart';
import 'package:petnest_saas/features/support/contact_case_labels.dart';
import 'package:petnest_saas/features/support/widgets/contact_feedback_widgets.dart';

void main() {
  test('新舊分類與缺少細分類的歷史案件相容', () {
    final cases = [
      {'category': '功能建議', 'subcategory': '會員與服務'},
      {'category': '排版建議'},
      {'category': 'BUG 回報'},
      {'category': '功能問題'},
      {'category': '歷史分類'},
      <String, String>{},
    ];
    expect(cases.where((d) => contactCategoryMatches(d, 'all')), hasLength(6));
    expect(cases.where((d) => contactCategoryMatches(d, '排版建議')), [cases[1]]);
    expect(cases.where((d) => contactCategoryMatches(d, '功能問題')), [cases[3]]);
    expect(cases.where((d) => contactCategoryMatches(d, '未分類')), [cases[5]]);
    expect(contactCaseCategoryLabel(cases.first), '功能建議 · 會員與服務');
    expect(contactCaseCategoryLabel(cases[3]), '功能問題');
    expect(contactCaseCategoryLabel({}), '未分類');
    expect(shopContactCaseCategories, containsAll(contactCaseCategories));
    expect(contactSubcategories('BUG 回報'), hasLength(6));
  });

  testWidgets('四色入口在手機桌機與放大文字下傳遞各自分類', (tester) async {
    for (final width in [320.0, 500.0, 720.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final scale in [1.0, 1.6]) {
        String? selected;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 1000),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ContactFeedbackOverview(
                      onCreate: (value) => selected = value,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        for (final category in contactFeedbackGroups) {
          final target = find.byKey(ValueKey('feedback-group-$category'));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          expect(selected, category);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('各入口先選細分類，表單與政策依主題獨立呈現', (tester) async {
    for (final width in [320.0, 1000.0]) {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final category in contactFeedbackGroups) {
        await tester.pumpWidget(
          MaterialApp(
            home: ShopContactRequestCreatePage(
              key: ValueKey('$width-$category'),
              shopId: 'test',
              initialCategory: category,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('feedback-title')), findsNothing);
        final topic = contactSubcategories(category).first.$1;
        await tester.tap(find.byKey(ValueKey('feedback-topic-$topic')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('feedback-title')), findsOneWidget);
        expect(find.text('$category › $topic'), findsOneWidget);
        final guidance = find.byType(ContactFeedbackGuidance);
        await tester.scrollUntilVisible(
          guidance,
          250,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('feedback-form')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(
          find.text(contactLayoutNotice),
          category == '排版建議' ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const ValueKey('feedback-device')),
          category == 'BUG 回報' ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('BUG 更換細分類保留草稿，驗證未填資料不送出', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: ShopContactRequestCreatePage(
          shopId: 'test',
          initialCategory: 'BUG 回報',
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('feedback-topic-預約與訂單')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('feedback-title')),
      '訂單無法建立',
    );
    await tester.enterText(
      find.byKey(const ValueKey('feedback-content')),
      '按下建立訂單之後畫面一直沒有回應',
    );
    await tester.ensureVisible(find.text('更換類型'));
    await tester.tap(find.text('更換類型'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('feedback-topic-付款與訂金')));
    await tester.pumpAndSettle();
    expect(find.text('訂單無法建立'), findsOneWidget);
    expect(find.text('按下建立訂單之後畫面一直沒有回應'), findsOneWidget);
    await tester.tap(find.text('送出 BUG 回報'));
    await tester.pumpAndSettle();
    expect(find.text('請選擇使用裝置'), findsOneWidget);
    expect(find.text('送出中…'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('建立案件先選主分類，返回細分類不會離開流程', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ShopContactRequestCreatePage(shopId: 'test')),
    );
    await tester.tap(find.byKey(const ValueKey('feedback-group-BUG 回報')));
    await tester.pumpAndSettle();
    expect(find.text('哪裡遇到問題？'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('feedback-topic-畫面與操作')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('feedback-topic-畫面與操作')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('哪裡遇到問題？'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('feedback-group-排版建議')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
