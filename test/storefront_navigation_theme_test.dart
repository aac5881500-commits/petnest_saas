import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';

void main() {
  testWidgets('店家跨頁與彈窗繼承實際店家，平台路由使用平台色', (tester) async {
    const platformColor = Color(0xff774491);
    final store = ShopFrontendTheme.fromHome(
      HomeThemeModel.modernDefault.copyWith(primaryColorValue: 0xff226644),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: platformColor,
          ).copyWith(primary: platformColor),
        ),
        home: StorefrontThemeFrame(
          shopId: 'shop-a',
          theme: store,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  storefrontPageRoute<void>(
                    context,
                    builder: (context) {
                      expect(
                        Theme.of(context).colorScheme.primary,
                        store.buttonColor,
                      );
                      expect(
                        context
                            .getInheritedWidgetOfExactType<
                              ShopFrontendThemeInherited
                            >()
                            ?.shopId,
                        'shop-a',
                      );
                      return Scaffold(
                        body: Column(
                          children: [
                            TextButton(
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (context) {
                                  expect(
                                    ShopFrontendTheme.of(context).buttonColor,
                                    store.buttonColor,
                                  );
                                  return AlertDialog(
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('關閉'),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              child: const Text('選日期'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (context) {
                                    expect(
                                      Theme.of(context).colorScheme.primary,
                                      platformColor,
                                    );
                                    expect(
                                      context
                                          .getInheritedWidgetOfExactType<
                                            ShopFrontendThemeInherited
                                          >(),
                                      isNull,
                                    );
                                    return const Scaffold(body: Text('平台頁面'));
                                  },
                                ),
                              ),
                              child: const Text('會員'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                child: const Text('進入預約'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('進入預約'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('選日期'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('關閉'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('會員'));
    await tester.pumpAndSettle();
    expect(find.text('平台頁面'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
