import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/environment_layout_settings.dart';
import 'package:petnest_saas/core/models/home_diary_setting.dart';
import 'package:petnest_saas/core/models/home_storybook_setting.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/theme/petnest_app_theme.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_diary_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_room_section.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_bottom_navigation.dart';
import 'home_diary_reference_test.dart' as fixture;
import 'home_diary_test.dart' show openShop;

void main() {
  for (final (name, color) in [('orange', 0xFFB75A17), ('green', 0xFF19563E)]) {
    testWidgets('storefront home uses $name including Material controls', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final base = PetNestAppTheme.build();
      final home = fixture.theme.copyWith(
        primaryColorValue: color,
        buttonBackgroundColorValue: color,
      );
      final tokens = ShopFrontendTheme.fromHome(home);
      final material = tokens.toMaterialTheme(base);
      expect(material.colorScheme.primary, Color(color));
      expect(material.progressIndicatorTheme.color, Color(color));
      expect(
        material.checkboxTheme.fillColor!.resolve({WidgetState.selected}),
        Color(color),
      );
      expect(
        material.filledButtonTheme.style!.minimumSize,
        base.filledButtonTheme.style!.minimumSize,
      );
      await fixture.loadFonts();
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(SizedBox).last);
      await tester.runAsync(() async {
        for (final path in [
          EnvironmentBuiltinPhotos.warmAsset,
          HomeDiarySetting.paperAsset,
          HomeStorybookSetting.trimAsset,
        ]) {
          await precacheImage(ExactAssetImage(path), context);
        }
      });
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: material.copyWith(
              textTheme: material.textTheme.apply(fontFamily: 'NotoSansTC'),
              appBarTheme: material.appBarTheme.copyWith(
                titleTextStyle: material.appBarTheme.titleTextStyle?.copyWith(
                  fontFamily: 'NotoSansTC',
                ),
              ),
            ),
            home: Scaffold(
              appBar: AppBar(title: const Text('日光貓旅')),
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  HomeDiaryCover(
                    setting: home.storybook.diary,
                    theme: home,
                    imageUrl: 'builtin-env:warm-room',
                  ),
                  const SizedBox(height: 12),
                  HomeDiaryChapter(
                    sectionId: 'rooms',
                    setting: home.storybook.diary,
                    theme: home,
                    child: ModernHomeRoomSection(
                      theme: home,
                      setting: fixture.draft.rooms,
                      roomTypes: fixture.rooms,
                      preview: false,
                      onOpenAllRooms: () {},
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: ModernBottomNavigation(
                theme: home,
                slots: fixture.draft.navigation.resolvedBottomSlots(openShop),
                selectedId: 'home',
                appearance: fixture.draft.navigation.bottomAppearance,
                surface: fixture.draft.navigation.bottomSurface,
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final output = Platform.environment['STOREFRONT_CAPTURE_DIR'];
      if (output != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final img = await boundary.toImage(pixelRatio: 1);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          await Directory(output).create(recursive: true);
          await File(
            '$output/home-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }
    });
  }
}
