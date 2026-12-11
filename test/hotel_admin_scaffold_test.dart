import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/hotel_admin_scaffold.dart';
import 'package:petnest_saas/features/shop/pages/shop_payment_setting_page.dart';

Widget panel(TextEditingController controller, ValueChanged<bool> changed) =>
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '收款方式',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text('依店內營運需求調整，確認後儲存設定。'),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.account_balance_outlined),
                  title: Text('銀行轉帳'),
                  subtitle: Text('讓飼主依訂單金額完成轉帳'),
                ),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(labelText: '收款戶名'),
                ),
                const SizedBox(height: 12),
                const TextField(decoration: InputDecoration(labelText: '銀行帳號')),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.receipt_long_outlined),
                  title: Text('訂金與付款'),
                  subtitle: Text('依原本付款規則設定'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('開放銀行轉帳'),
                  value: true,
                  onChanged: changed,
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(label: Text('固定訂金'), selected: true),
                    ChoiceChip(label: Text('依比例計算'), selected: false),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.check),
          label: const Text('儲存設定'),
        ),
      ],
    );
void main() {
  setUpAll(() async {
    await (FontLoader(
      'jfOpenHuninn',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final size in [const Size(390, 1000), const Size(1440, 1000)]) {
    testWidgets(
      'actual payment tabs and editing work with shared style at ${size.width}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var changes = 0;
        final capture = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'jfOpenHuninn'),
              home: ShopPaymentSettingPage(
                shopId: 'fixture',
                showTaskCenterButton: false,
                tabPages: [
                  panel(controller, (_) => changes++),
                  const Center(child: Text('優惠內容')),
                  const Center(child: Text('點數內容')),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'PetNest 貓咪旅店');
        await tester.pumpAndSettle();
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        expect(changes, 1);
        final folder = Platform.environment['HOTEL_ADMIN_CAPTURE_DIR'];
        if (folder != null) {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final screenshot = await boundary.toImage(pixelRatio: 1);
            final bytes = await screenshot.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory(folder).create(recursive: true);
            await File(
              '$folder/hotel-admin-${size.width.toInt()}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            screenshot.dispose();
          });
        }
        await tester.tap(find.text('優惠設定'));
        await tester.pumpAndSettle();
        expect(find.text('優惠內容'), findsOneWidget);
        await tester.tap(find.text('點數設定'));
        await tester.pumpAndSettle();
        expect(find.text('點數內容'), findsOneWidget);
        await tester.tap(find.text('收款設定'));
        await tester.pumpAndSettle();
        expect(controller.text, 'PetNest 貓咪旅店');
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('wide workbench retains viewport and settings stay bounded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final content = GlobalKey();
    Future<void> pump(bool wide) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HotelAdminScaffold(
            wide: wide,
            appBar: AppBar(title: const Text('設定')),
            body: ColoredBox(key: content, color: Colors.white),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump(false);
    expect(tester.getSize(find.byKey(content)).width, lessThanOrEqualTo(1320));
    await pump(true);
    expect(tester.getSize(find.byKey(content)).width, 1600);
  });
  testWidgets(
    'back, footer action and disabled controls retain behavior at large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var saved = 0;
      var back = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: HotelAdminScaffold(
            appBar: AppBar(
              title: const Text('入住前準備'),
              leading: IconButton(
                onPressed: () => back++,
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            body: ListView(
              children: const [
                Card(
                  child: ListTile(
                    title: Text('準備內容'),
                    subtitle: Text('保留現有設定與操作方式'),
                  ),
                ),
                FilledButton(onPressed: null, child: Text('權限不足')),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: () => saved++,
                  child: const Text('儲存內容'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.tap(find.text('儲存內容'));
      expect(back, 1);
      expect(saved, 1);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '權限不足'))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'semantic error colors remain inherited and customer theme is not modified',
    () {
      final base = ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      );
      expect(
        HotelAdminStyle.theme(base).colorScheme.error,
        base.colorScheme.error,
      );
      expect(base.colorScheme.primary, isNot(HotelAdminStyle.accent));
    },
  );
}
