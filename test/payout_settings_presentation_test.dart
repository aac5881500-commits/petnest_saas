import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/pages/shop_line_pay_setting_page.dart';
import 'package:petnest_saas/features/shop/widgets/payout_setting_widgets.dart';

void main() {
  Widget app(Widget child, {double textScale = 1}) => MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff315f53)),
      fontFamily: 'NotoSansTC',
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(body: child),
  );
  void viewport(WidgetTester tester, double width, {double height = 900}) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('手機大字仍能開啟費率表，明確區分平台抽成與第三方含稅費用', (tester) async {
    viewport(tester, 320);
    await tester.pumpWidget(
      app(
        const PayoutSettingsList(children: [PayoutCommissionNotice()]),
        textScale: 1.35,
      ),
    );
    expect(find.text('訂單抽成 0%'), findsOneWidget);
    expect(
      tester.getSize(find.byType(PayoutCommissionNotice)).height,
      lessThan(110),
    );
    expect(find.text('金流交易手續費另計'), findsOneWidget);
    await tester.tap(find.text('費用說明'));
    await tester.pumpAndSettle();
    expect(find.text('收款費用說明'), findsOneWidget);
    expect(find.text('每筆 2.75%'), findsOneWidget);
    expect(find.textContaining('NT\$1 信用卡訂單處理費'), findsOneWidget);
    expect(find.text('每筆 1%'), findsOneWidget);
    expect(find.text('每筆 NT\$31'), findsOneWidget);
    final lineFee = find.text('每筆 3%（未稅）');
    await tester.ensureVisible(lineFee);
    await tester.pumpAndSettle();
    expect(lineFee, findsOneWidget);
    expect(find.textContaining('3.15%'), findsOneWidget);
    expect(find.textContaining('2026/12/13'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1200.0]) {
    testWidgets('LINE Pay 設定在 $width 寬顯示引導、測試帳號入口及隱私說明', (tester) async {
      viewport(tester, width);
      await tester.pumpWidget(
        app(
          ShopLinePaySettingPage(
            shopId: 'preview',
            invoke: (_, data) async => {
              'reviewStatus': 'not_configured',
              'environment': 'sandbox',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('申請測試帳號'), findsOneWidget);
      expect(find.text('訂單抽成 0%'), findsOneWidget);
      expect(find.text('尚未設定'), findsOneWidget);
      final secret = find.widgetWithText(TextFormField, 'Channel Secret');
      await tester.ensureVisible(secret);
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(secret).enabled, isTrue);
      final privacy = find.byType(PayoutPrivacyNotice);
      await tester.ensureVisible(privacy);
      await tester.pumpAndSettle();
      expect(find.textContaining('PetNest 不收集或儲存'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('平台暫停時即使已核准，仍不能啟用收款或修改密鑰', (tester) async {
    viewport(tester, 360);
    await tester.pumpWidget(
      app(
        ShopLinePaySettingPage(
          shopId: 'preview',
          invoke: (_, data) async => {
            'reviewStatus': 'approved',
            'environment': 'production',
            'platformSuspended': true,
            'merchantName': '測試店家',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('平台已暫停'), findsOneWidget);
    final toggle = find.byType(SwitchListTile);
    await tester.ensureVisible(toggle);
    expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);
    expect(find.widgetWithText(TextFormField, 'Channel Secret'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('介面預覽擷取與行動版排版檢查', (tester) async {
    viewport(tester, 420, height: 1500);
    final font = FontLoader('NotoSansTC')
      ..addFont(
        rootBundle.load('assets/fonts/NotoSansTC-VariableFont_wght.ttf'),
      );
    await tester.runAsync(() => font.load());
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await tester.runAsync(() => icons.load());
    final key = GlobalKey();
    await tester.pumpWidget(
      app(
        RepaintBoundary(
          key: key,
          child: ShopLinePaySettingPage(
            shopId: 'preview',
            invoke: (_, data) async => {
              'reviewStatus': 'not_configured',
              'environment': 'sandbox',
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final output = Platform.environment['PAYOUT_REVIEW_SCREENSHOT'];
    if (output != null) {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(output).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
}
