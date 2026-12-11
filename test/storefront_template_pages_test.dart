import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petnest_saas/core/models/about_page_setting.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/environment_image_frame_setting.dart';
import 'package:petnest_saas/core/models/environment_intro_style.dart';
import 'package:petnest_saas/core/models/environment_presentation.dart';
import 'package:petnest_saas/core/models/home_appearance_preset.dart';
import 'package:petnest_saas/core/models/pre_arrival_guide_model.dart';
import 'package:petnest_saas/core/models/room_intro_appearance.dart';
import 'package:petnest_saas/core/models/store_appearance_model.dart';
import 'package:petnest_saas/core/models/store_product_model.dart';
import 'package:petnest_saas/core/models/storefront_template_suite.dart';
import 'package:petnest_saas/core/services/storefront_template_service.dart';
import 'package:petnest_saas/core/widgets/daily_care_journal_renderer.dart';
import 'package:petnest_saas/features/booking/pages/pre_arrival_guide_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_environment_page.dart';
import 'package:petnest_saas/features/shop/widgets/about/about_intro_view.dart';
import 'package:petnest_saas/features/shop/widgets/environment/environment_intro_view.dart';
import 'package:petnest_saas/features/shop/widgets/room/room_intro_list.dart';
import 'package:petnest_saas/features/shop/widgets/room/room_type_detail_content.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_product_card.dart';
import 'daily_care_selected_templates_test.dart' show record, stay;
import 'home_storybook_test.dart' show fixture;

void main() {
  for (final preset in homeAppearancePresets) {
    test(
      '${preset.id} buttons track a single primary-color edit and allow an explicit override',
      () {
        final initial = preset.apply(fixture()).theme;
        expect(initial.buttonFollowsPrimary, isTrue);
        expect(initial.buttonTextMode, 'auto');
        for (final color in [0xff182946, 0xfffbf6d3]) {
          final edited = initial.copyWith(primaryColorValue: color);
          final tokens = ShopFrontendTheme.fromHome(edited);
          expect(tokens.buttonColor.toARGB32(), color);
          expect(
            tokens.onPrimaryColor,
            ShopFrontendTheme.contrastOn(tokens.buttonColor),
          );
        }
        final custom = initial.copyWith(buttonBackgroundColorValue: 0xff624456);
        expect(
          custom
              .copyWith(primaryColorValue: 0xff18765b)
              .buttonBackgroundColor
              .toARGB32(),
          0xff624456,
        );
      },
    );
    testWidgets(
      '${preset.id} renders its room, guide, information, journal and store pages',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final suite = preset.suite;
        final theme = preset.apply(fixture()).theme;
        final shop = suite.shopWrite(preset.id, {
          'name': '測試貓旅館',
          'aboutTitle': '我們的旅館',
          'aboutDescription': '每日陪伴與照護',
        });
        Future<void> render(Widget page) async {
          await tester.pumpWidget(
            MaterialApp(
              home: StorefrontThemeFrame(
                shopId: 'test',
                theme: ShopFrontendTheme.fromHome(theme),
                child: Scaffold(body: page),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${preset.id} / ${page.runtimeType}',
          );
        }

        final rooms = RoomIntroAppearance.fromShop(shop);
        final room = {
          'id': 'tatami',
          'name': '榻榻米房',
          'price': 900,
          'capacity': 2,
        };
        await render(
          SingleChildScrollView(
            child: RoomIntroList(
              rooms: [room],
              setting: rooms.list,
              theme: theme,
              onOpen: (_) {},
            ),
          ),
        );
        expect(find.text('榻榻米房'), findsWidgets);
        await render(
          RoomTypeDetailContent(
            roomType: room,
            theme: theme,
            appearance: rooms.detail,
            showChrome: true,
            previewOnly: true,
          ),
        );
        expect(find.text('榻榻米房'), findsWidgets);

        await render(
          EnvironmentIntroView(
            style: const EnvironmentIntroStyle(),
            theme: theme,
            presentation: EnvironmentPresentation.fromMap(
              shop['environmentIntro']['environmentPresentation'],
            ),
            heroTitle: '旅館環境',
            heroSubtitle: '',
            heroImageUrl: '',
            heroFrame: const EnvironmentImageFrameSetting(
              slot: EnvironmentImageSlot.hero,
            ),
            bannerTitle: '',
            bannerImageUrl: '',
            bannerFrame: const EnvironmentImageFrameSetting(
              slot: EnvironmentImageSlot.middleBanner,
            ),
            features: const [],
            galleryImages: const [],
            careItems: const [],
            bottomNote: '',
            imageBuilder: environmentIntroNetworkImage,
            featureIconOf: environmentIntroIcon,
          ),
        );
        expect(find.text('旅館環境'), findsWidgets);
        await render(
          AboutIntroView(
            shop: shop,
            setting: AboutPageSetting.fromShop(shop),
            theme: theme,
          ),
        );
        expect(find.text('我們的旅館'), findsWidgets);

        final storedGuide = StorefrontTemplateService.guideWrite(
          suite: suite,
          shopId: 'test',
          serviceType: 'accommodation',
          existing: null,
          uid: 'owner',
        );
        final guide =
            PreArrivalGuideModel.fromMap(
              shopId: 'test',
              serviceType: 'accommodation',
              data: storedGuide,
            ).copyWith(
              enabled: true,
              blocks: const [
                PreArrivalGuideBlock(
                  id: 'blanket',
                  type: 'text',
                  text: '帶一條熟悉的毯子',
                ),
              ],
            );
        await render(PreArrivalGuidePage(guide: guide));
        expect(find.text('帶一條熟悉的毯子'), findsWidgets);

        await render(
          DailyCareJournalRenderer(
            setting: DailyCareSettingModel.fromMap(shop['dailyCareSetting']),
            stay: stay,
            dateKeys: const ['2026/09/16'],
            selectedDateKey: '2026/09/16',
            sessionTabs: const [],
            selectedSessionIndex: 0,
            record: record(),
          ),
        );
        expect(find.byType(DailyCareJournalRenderer), findsOneWidget);

        final store = StoreHomeDisplaySettings.fromMap(
          StorefrontTemplateSuite.storeFields,
        );
        expect(store.resolveTheme(theme).primaryColor, theme.primaryColor);
        await render(
          SizedBox(
            width: 250,
            height: 380,
            child: StoreProductCard(
              theme: store.resolveTheme(theme),
              appearance: store.storeAppearance,
              product: StoreProductModel(
                id: 'p',
                shopId: 'test',
                name: '貓咪玩具',
                price: 200,
                enabled: true,
                featured: false,
                useInventory: false,
                sortOrder: 0,
                createdAt: DateTime(2026, 1, 1),
                updatedAt: DateTime(2026, 1, 1),
              ),
              onTap: () {},
            ),
          ),
        );
        expect(find.text('貓咪玩具'), findsOneWidget);
      },
    );
  }
}
