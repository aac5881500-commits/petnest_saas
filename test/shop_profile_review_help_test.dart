import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/shop_profile_security_card.dart';

Widget host(Widget child, {double scale = 1}) => MaterialApp(
  theme: ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF52629A)),
    fontFamily: Platform.environment.containsKey('PROFILE_PREVIEW')
        ? 'ProfilePreview'
        : null,
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(backgroundColor: const Color(0xFFF7F6F3), body: child),
);

void main() {
  setUpAll(() async {
    if (!Platform.environment.containsKey('PROFILE_PREVIEW')) return;
    for (final spec in [
      ('ProfilePreview', 'C:/Windows/Fonts/msjh.ttc'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ),
    ]) {
      final loader = FontLoader(spec.$1)
        ..addFont(
          Future.value(ByteData.sublistView(await File(spec.$2).readAsBytes())),
        );
      await loader.load();
    }
  });
  for (final width in [320.0, 920.0]) {
    testWidgets('審核說明在 $width 寬與放大文字可讀、可捲動、可關閉', (tester) async {
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.binding.setSurfaceSize(Size(width, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ShopProfileSecurityCard(
                onHelp: () => showShopProfileReviewHelp(context),
              ),
            ),
          ),
          scale: 1.4,
        ),
      );
      await tester.tap(find.byTooltip('資料修改說明'));
      await tester.pumpAndSettle();
      expect(find.text('為什麼需要平台審核？'), findsOneWidget);
      expect(find.textContaining('詐騙冒用'), findsOneWidget);
      expect(find.textContaining('帳號遭盜用'), findsOneWidget);
      expect(find.textContaining('原資料與收款帳號維持不變'), findsOneWidget);
      expect(find.textContaining('保證杜絕'), findsNothing);
      final last = find.textContaining('若需補充資料');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (width < 720) {
        await tester.tap(find.byTooltip('關閉說明'));
      } else {
        await tester.tap(find.text('我知道了'));
      }
      await tester.pumpAndSettle();
      expect(find.text('為什麼需要平台審核？'), findsNothing);
    });
  }
  testWidgets('重要資料與日常設定有不同標示，小螢幕文字不溢出', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        const SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              ShopProfileSection(
                title: '聯絡與地址',
                icon: Icons.location_on_outlined,
                directEdit: false,
                children: [Text('原資料維持使用')],
              ),
              SizedBox(height: 12),
              ShopProfileSection(
                title: '社群與顯示設定',
                icon: Icons.public_outlined,
                directEdit: true,
                children: [Text('日常設定')],
              ),
            ],
          ),
        ),
        scale: 1.4,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('變更需平台審核'), findsOneWidget);
    expect(find.text('可直接儲存'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('元件視覺預覽（示意資料）', (tester) async {
    if (!Platform.environment.containsKey('PROFILE_PREVIEW')) return;
    await tester.binding.setSurfaceSize(const Size(390, 1700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    Widget field(String label, String value) => TextFormField(
      initialValue: value,
      readOnly: true,
      style: const TextStyle(fontSize: 14, color: Color(0xFF26334B)),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFF5F6F8),
        suffixIcon: const Icon(Icons.lock_outline, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDBDFE7)),
        ),
      ),
    );
    await tester.pumpWidget(
      host(
        RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: const Color(0xFFF7F6F3),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '店家基本資料',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  ShopProfileSecurityCard(onHelp: () {}),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text('店家認證：未認證')),
                      Chip(label: Text('平台顯示：已公開')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ShopProfileSection(
                    title: '聯絡與地址',
                    icon: Icons.location_on_outlined,
                    directEdit: false,
                    footer: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.edit_note),
                      label: const Text('申請電話／地址修改'),
                    ),
                    children: [
                      field('聯絡電話', '03-0000000'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: field('縣市', '新竹縣')),
                          const SizedBox(width: 12),
                          Expanded(child: field('區域', '竹北市')),
                        ],
                      ),
                      const SizedBox(height: 16),
                      field('詳細地址', '示意路一號'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ShopProfileSection(
                    title: '店名與商業資料',
                    icon: Icons.storefront_outlined,
                    directEdit: false,
                    footer: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.edit_note),
                      label: const Text('申請修改店名、字號或統編'),
                    ),
                    children: [
                      field('店名', 'PetNest 示意旅店'),
                      const SizedBox(height: 12),
                      field('店家類型', '貓咪旅店'),
                      const SizedBox(height: 12),
                      field('特寵字號', '尚未設定'),
                      const SizedBox(height: 12),
                      field('統編', '尚未設定'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const ShopProfileSection(
                    title: '社群與顯示設定',
                    icon: Icons.public_outlined,
                    directEdit: true,
                    children: [Text('LINE・Instagram・Facebook')],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory(Platform.environment['PROFILE_PREVIEW']!);
      await folder.create(recursive: true);
      await File(
        '${folder.path}/profile-components-390.png',
      ).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  });
}
