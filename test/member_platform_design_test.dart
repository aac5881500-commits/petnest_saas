import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/member/widgets/member_platform_style.dart';
import 'package:petnest_saas/features/member/widgets/member_ui_tokens.dart';
import 'package:petnest_saas/features/member/widgets/member_lifestyle_tile.dart';
import 'package:petnest_saas/features/member/widgets/member_shop_scope_label.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'PlatformPreview',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('platform palette ignores a surrounding shop appearance', (
    t,
  ) async {
    for (final color in [0xFF00FF00, 0xFF0000FF]) {
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ShopFrontendThemeInherited(
            theme: ShopFrontendTheme.fromHome(
              HomeThemeModel.modernDefault.copyWith(primaryColorValue: color),
            ),
            child: MemberPlatformScope(
              child: Builder(
                builder: (context) {
                  expect(
                    ShopFrontendTheme.of(context).primaryColor,
                    MemberPlatformStyle.home.primaryColor,
                  );
                  expect(
                    MemberUi.of(context).primaryColor,
                    MemberPlatformStyle.home.primaryColor,
                  );
                  expect(
                    Theme.of(context).colorScheme.primary,
                    isNot(Color(color)),
                  );
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
    }
  });
  testWidgets(
    'service cards align with long shop attribution and enlarged text',
    (t) async {
      t.view.physicalSize = const Size(390, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final capture = GlobalKey();
      for (final scale in [1.0, 1.6]) {
        await t.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'PlatformPreview'),
              home: MemberPlatformScope(
                child: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(
                      size: const Size(390, 1000),
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: DecoratedBox(
                      decoration: MemberPlatformStyle.background,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const MemberPlatformHeading(),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final name in [
                                '我的優惠券',
                                '我的評價',
                                '我的點數',
                                '通知設定',
                              ])
                                MemberLifestyleTile(
                                  width: 173,
                                  theme: MemberPlatformStyle.home,
                                  tint: const Color(0xFFECE5FA),
                                  icon: Icons.stars_outlined,
                                  title: name,
                                  subtitle: '查看你的會員權益與紀錄',
                                  attribution: name == '我的評價'
                                      ? null
                                      : const MemberShopScopeLabel(
                                          shopId: 's',
                                          shopName: 'PetNest 測試旅店（請勿預約）',
                                          compact: true,
                                        ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final tiles = find.byType(MemberLifestyleTile);
        expect(t.getSize(tiles.first).height, t.getSize(tiles.at(1)).height);
        expect(t.getTopLeft(tiles.first).dy, t.getTopLeft(tiles.at(1)).dy);
        expect(t.takeException(), isNull);
        if (scale == 1 &&
            Platform.environment['PLATFORM_MEMBER_PREVIEW'] != null) {
          await t.runAsync(() async {
            final image =
                await (capture.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              Platform.environment['PLATFORM_MEMBER_PREVIEW']!,
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    },
  );
}
