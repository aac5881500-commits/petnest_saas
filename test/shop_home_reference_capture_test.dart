import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/auth/widgets/shop_home_templates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final entry in {
      'NotoSansTC': 'assets/fonts/NotoSansTC-VariableFont_wght.ttf',
      'NotoSerifTC': 'assets/fonts/NotoSerifTC-VariableFont_wght.ttf',
      'KleeOne': 'assets/fonts/KleeOne-Regular.ttf',
      'jfOpenHuninn': 'assets/fonts/jf-openhuninn-2.1.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      final loader = FontLoader(entry.key)
        ..addFont(rootBundle.load(entry.value));
      await loader.load();
    }
  });
  testWidgets(
    'capture all actual layouts with fixture photos and bundled fonts',
    (tester) async {
      final previousShadows = debugDisableShadows; debugDisableShadows = false; addTearDown(() => debugDisableShadows = previousShadows); tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final output = Directory(
        Platform.environment['PETNEST_TEMPLATE_PREVIEW_DIR']!,
      );
      for (final width in [1200.0, 390.0]) {
        tester.view.physicalSize = Size(width, 3000);
        for (final template in ShopHomeTemplate.all) {
          final key = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RepaintBoundary(
                    key: key,
                    child: ShopHomePreviewFrame(template: template, child: ShopHomeTemplateView(
                      template: template,
                      shopName: '日光貓旅',
                      shopId: 'SHOP0018',
                      shopCode: 'SHOP0018',
                      location: '新竹縣・竹北市',
                      coverUrl: 'builtin-env:warm-shop',
                      logoUrl: '',
                      isPublic: true,
                      isOpenNow: true,
                      role: '店主',
                      serviceText: '貓咪旅館',
                      hours: '10:00–20:00',
                      canEdit: true,
                      onEnter: () {},
                      onEditMedia: () {},
                      statsFuture: Future.value({
                        'pendingOrders': 0,
                        'transferUploadedOrders': 4,
                        'memberCount': 4,
                      }),
                      galleryUrls: const [
                        'builtin-env:warm-room',
                        'builtin-env:gallery-rest',
                      ],
                    ),
                  )),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            for (final asset in [
              'assets/images/my_shop_reference_book_spread_v1.png',
              'assets/images/my_shop_reference_book_page_v1.png',
              'assets/images/my_shop_reference_dried_flowers_v1.png',
              'assets/images/my_shop_reference_paper_clip_v1.png',
              'assets/images/my_shop_reference_paper_stock_v1.png',
              'assets/images/my_shop_reference_window_shadow_v1.png',
              'assets/images/my_shop_material_embroidery_cat_v1.png',
              'assets/images/my_shop_material_stamp_cat_v1.png',
              'assets/images/my_shop_material_cork_v1.png',
              'assets/images/my_shop_material_linen_v1.png',
              'assets/images/my_shop_material_plaster_v1.png',
              'assets/images/my_shop_material_walnut_v1.png',
              'assets/images/my_shop_material_brass_pin_v1.png',
              'assets/images/my_shop_material_brass_clip_v1.png',
              'assets/images/my_shop_cat_sleep_v2.png',
              'assets/images/my_shop_cat_sit_v2.png',
              'assets/images/my_shop_olive_branch_v2.png',
              'assets/images/my_shop_rose_branch_v2.png',
              'assets/images/home_warm_photo_atlas_v1.png',
              'assets/images/environment_warm_photos_v1.png',
            ]) {
              await precacheImage(
                AssetImage(asset),
                tester.element(find.byType(Scaffold).first),
              );
            }
          });
          await tester.pumpAndSettle();
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await output.create(recursive: true);
            await File(
              '${output.path}/${template.id}-${width.toInt()}.png',
            ).writeAsBytes(data!.buffer.asUint8List());
            image.dispose();
          });
          expect(
            tester.takeException(),
            isNull,
            reason: '${template.id}/$width',
          );
        }
      }
      debugDisableShadows = previousShadows;
    },
  );
}
