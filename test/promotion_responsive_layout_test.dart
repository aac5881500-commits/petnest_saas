import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/discount_campaign_type_picker.dart';
import 'package:petnest_saas/features/shop/widgets/discount_hub_host.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_copy_suggestion.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_editor_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'PromotionPreview',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  void size(WidgetTester t, double width, {double height = 900}) {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  Widget app(Widget home, {double scale = 1}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'PromotionPreview',
      colorScheme: ColorScheme.fromSeed(seedColor: promotionAccent),
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  );
  Future<void> capture(WidgetTester t, GlobalKey key, String filename) async {
    final dir = Platform.environment['PROMOTION_LAYOUT_CAPTURE_DIR'];
    if (dir == null) return;
    await t.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(dir).create(recursive: true);
      await File(
        '$dir/$filename.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final width in [320.0, 390.0, 768.0, 1000.0, 1440.0]) {
    testWidgets(
      'editor keeps all validation fields and save action reachable at $width',
      (t) async {
        size(t, width);
        final form = GlobalKey<FormState>();
        bool? valid;
        await t.pumpWidget(
          app(
            Scaffold(
              body: Form(
                key: form,
                child: PromotionEditorLayout(
                  header: const Text('建立優惠活動'),
                  preview: const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('訂單優惠示意'),
                    ),
                  ),
                  children: [
                    const SizedBox(height: 1100, child: Text('優惠條件')),
                    TextFormField(
                      decoration: const InputDecoration(labelText: '活動名稱'),
                      validator: (v) => (v ?? '').isEmpty ? '請輸入活動名稱' : null,
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: PromotionSaveBar(
                summary: '滿 5 晚・房價 9 折・不可與優惠券併用',
                label: '儲存活動',
                onSave: () => valid = validatePromotionForm(form),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('儲存活動').hitTestable(), findsOneWidget);
        await t.tap(find.text('儲存活動'));
        await t.pumpAndSettle();
        expect(valid, isFalse);
        expect(find.text('請輸入活動名稱').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final width in [320.0, 600.0, 1200.0]) {
    testWidgets(
      'management actions remain separate and tappable with large text at $width',
      (t) async {
        size(t, width);
        var create = 0;
        var center = 0;
        var details = 0;
        await t.pumpWidget(
          app(
            Scaffold(
              body: SingleChildScrollView(
                child: PromotionManagementRow(
                  icon: Icons.confirmation_number_outlined,
                  color: Colors.deepPurple,
                  title: '優惠券模板',
                  description: '製作後先發放給會員使用，不會自動套用。',
                  badge: '1 種券模板・已發放 1 張',
                  onTap: () => details++,
                  actionLabel: '開啟優惠券中心',
                  onAction: () => center++,
                  secondaryActionLabel: '製作優惠券',
                  onSecondaryAction: () => create++,
                ),
              ),
            ),
            scale: 1.5,
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('製作優惠券'));
        await t.tap(find.text('開啟優惠券中心'));
        expect(create, 1);
        expect(center, 1);
        expect(details, 0);
        await t.tap(find.text('優惠券模板'));
        expect(details, 1);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('type picker is readable with enlarged text at $width', (
      t,
    ) async {
      size(t, width, height: 1000);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: app(
            DiscountCampaignTypePickerPage(onPicked: (_) {}),
            scale: width == 320 ? 1.5 : 1,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await capture(t, key, 'promotion-types-${width.toInt()}');
    });
  }

  testWidgets(
    'tablet editor opens at the 720px breakpoint without an invalid clamp',
    (t) async {
      size(t, 720);
      await t.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => presentDiscountEditor<void>(
                  context: context,
                  child: const Scaffold(body: Text('編輯器已開啟')),
                ),
                child: const Text('開啟'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('開啟'));
      await t.pumpAndSettle();
      expect(find.text('編輯器已開啟'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  for (final width in [390.0, 1440.0]) {
    testWidgets('editor components visually fit mobile and desktop at $width', (
      t,
    ) async {
      size(t, width, height: 1000);
      final name = TextEditingController(text: '長住 5 晚享 9 折');
      final description = TextEditingController();
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: app(
            Scaffold(
              backgroundColor: promotionCanvas,
              appBar: AppBar(title: const Text('建立長住優惠')),
              body: PromotionEditorLayout(
                preview: const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '住宿訂單示意',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 20),
                        Text('房價 NT\$3,000'),
                        SizedBox(height: 16),
                        Text('優惠折抵 −NT\$300'),
                        Divider(height: 32),
                        Text('預估應付 NT\$2,700'),
                        SizedBox(height: 12),
                        Text('此為設定示意，實際依訂單條件計算。'),
                      ],
                    ),
                  ),
                ),
                children: [
                  const PromotionSectionHeading(
                    number: '01',
                    title: '設定優惠條件',
                    subtitle: '先決定適用服務、資格與優惠內容。',
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '優惠內容',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: '5',
                            decoration: const InputDecoration(
                              labelText: '最低入住晚數',
                              suffixText: '晚',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: '10',
                            decoration: const InputDecoration(
                              labelText: '折抵比例',
                              suffixText: '%',
                              helperText: '相當於房價 9 折',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const PromotionSectionHeading(
                    number: '02',
                    title: '寫下活動文案',
                    subtitle: '可選用建議，也能自行編輯。',
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          PromotionCopySuggestion(
                            name: name.text,
                            description: '入住滿 5 晚享 9 折。\n適用服務：住宿。\n不可與優惠券併用。',
                            nameController: name,
                            descriptionController: description,
                          ),
                          TextFormField(
                            controller: name,
                            decoration: const InputDecoration(
                              labelText: '活動名稱',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: PromotionSaveBar(
                summary: '長住優惠｜住宿｜享 9 折｜啟用中',
                label: '建立優惠活動',
                onSave: () {},
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await capture(t, key, 'promotion-editor-components-${width.toInt()}');
      await t.pumpWidget(const SizedBox());
      name.dispose();
      description.dispose();
    });
  }
}
