import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/core/models/home_appearance_preset.dart';
import 'package:petnest_saas/core/models/room_intro_appearance.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/models/storefront_template_suite.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/booking/pages/booking_success_page.dart';
import 'package:petnest_saas/features/booking/widgets/booking_success_content.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_arrival_layout.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_entry_service_card.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_room_type_options.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_step_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/booking/daycare_booking_summary_card.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_room_section.dart';
import 'package:petnest_saas/features/shop/widgets/room/room_intro_list.dart';
import 'package:petnest_saas/features/shop/widgets/room/room_type_detail_content.dart';
import 'home_storybook_test.dart' show fixture;
import 'storefront_booking_render_test.dart' as booking;

// Real storefront widgets, with local room, pet and date fixtures in place of Firebase.
Widget storefront(String presetId) {
  final preset = homeAppearancePresetById(presetId)!;
  final draft = preset.apply(fixture());
  final suite = StorefrontTemplateSuite.suites[presetId]!;
  final shop = suite.shopWrite(presetId, {
    'name': booking.shopName,
    'homeAppearance': {
      'layout': 'modern',
      'modern': {'themeColors': draft.theme.toMap()},
    },
  });
  final tokens = ShopFrontendTheme.fromShop(shop);
  final look = BookingPageAppearance.fromShop(shop);
  final rooms = RoomIntroAppearance.fromShop(shop);
  void open(BuildContext context, WidgetBuilder builder) => Navigator.of(
    context,
  ).push(storefrontPageRoute<void>(context, builder: builder));
  Widget stay(BuildContext context, int step) => booking.stayStep(
    tokens.home,
    step,
    activeAppearance: look,
    onNext: () {
      if (step < 3) {
        open(context, (c) => stay(c, step + 1));
      } else {
        open(
          context,
          (_) => BookingSuccessPage(
            shopId: 'example',
            shopName: booking.shopName,
            appearance: look,
            roomTypeName: '森林套房',
            startDate: booking.arrival,
            endDate: booking.departure,
            petCount: 1,
            totalPrice: 2400,
          ),
        );
      }
    },
  );
  Widget details(BuildContext context) => Scaffold(
    body: RoomTypeDetailContent(
      roomType: booking.room,
      theme: tokens.home,
      appearance: rooms.detail,
    ),
    bottomNavigationBar: RoomTypeDetailBookBar(
      theme: tokens.home,
      isIntroMode: true,
      onBook: () => open(context, (c) => stay(c, 1)),
    ),
  );
  Widget roomList(BuildContext context) => Scaffold(
    body: RoomIntroList(
      rooms: const [booking.room],
      setting: rooms.list,
      theme: tokens.home,
      onOpen: (_) => open(context, details),
    ),
  );
  return StorefrontThemeFrame(
    shopId: 'example',
    theme: tokens,
    child: Builder(
      builder: (context) => Scaffold(
        body: ListView(
          children: [
            ModernHomeRoomSection(
              theme: tokens.home,
              setting: draft.rooms,
              roomTypes: const [booking.room],
              preview: false,
              onOpenRoom: (_) => open(context, roomList),
              onOpenAllRooms: () => open(context, roomList),
            ),
            BookingEntryServiceCard(
              title: '安親預約',
              subtitle: '日間陪伴',
              imageUrl: '',
              fallbackIcon: Icons.pets,
              onTap: () => open(context, (_) => booking.daycare(shop, step: 1)),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  for (final id in ['catDiary', 'creamOrange']) {
    testWidgets(
      '$id follows the published preset through room, stay and daycare screens',
      (tester) async {
        final output = Platform.environment['STOREFRONT_PRESET_RENDER_DIR'];
        if (output != null) await tester.runAsync(booking.loadFonts);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final boundary = GlobalKey();
        if (output != null) {
          await tester.pumpWidget(const MaterialApp(home: SizedBox()));
          final context = tester.element(find.byType(SizedBox).last);
          await tester.runAsync(() async {
            for (final path in [
              'assets/images/booking_cream_hero_v1.png',
              BookingPageAppearance.defaultHero,
            ]) {
              await precacheImage(AssetImage(path), context);
            }
          });
        }
        final app = MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'jfOpenHuninn'),
          home: storefront(id),
        );
        await tester.pumpWidget(RepaintBoundary(key: boundary, child: app));
        await tester.pumpAndSettle();
        final suite = StorefrontTemplateSuite.suites[id]!;
        final tokens = ShopFrontendTheme.fromHome(
          homeAppearancePresetById(id)!.apply(fixture()).theme,
        );
        Future<void> check(String page, Finder probe) async {
          expect(tester.takeException(), isNull, reason: '$id/$page');
          final ctx = tester.element(probe.first);
          expect(
            ShopFrontendTheme.of(ctx).primaryColor,
            tokens.primaryColor,
            reason: page,
          );
          expect(
            Theme.of(ctx).colorScheme.primary,
            tokens.buttonColor,
            reason: page,
          );
          if (output != null) {
            await tester.runAsync(() async {
              final image =
                  await (boundary.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage(pixelRatio: 1.5);
              try {
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await Directory(output).create(recursive: true);
                await File(
                  '$output/$id-$page.png',
                ).writeAsBytes(bytes!.buffer.asUint8List());
              } finally {
                image.dispose();
              }
            });
          }
        }

        Future<void> tap(Finder f) async {
          await tester.ensureVisible(f.first);
          await tester.tap(f.first);
          await tester.pumpAndSettle();
        }

        await check('home', find.byType(ModernHomeRoomSection));
        final home = tester.widget<ModernHomeRoomSection>(
          find.byType(ModernHomeRoomSection),
        );
        home.onOpenAllRooms!();
        await tester.pumpAndSettle();
        final roomList = find.byType(RoomIntroList);
        await check('rooms', roomList);
        expect(
          tester.widget<RoomIntroList>(roomList).setting.layout,
          suite.rooms,
        );
        await tap(find.byKey(const ValueKey('room-intro-card-forest')));
        final detail = find.byType(RoomTypeDetailContent);
        await check('room', detail);
        expect(
          tester.widget<RoomTypeDetailContent>(detail).appearance!.layout,
          suite.roomDetail,
        );
        await tap(find.text('我要預約'));
        final arrival = find.byType(BookingArrivalLayout);
        await check('stay-1', arrival);
        expect(
          tester.widget<BookingArrivalLayout>(arrival).style,
          suite.bookingStyle,
        );
        await tap(find.byType(BookingPrimaryButton));
        await check('stay-2', find.byType(BookingRoomTypeOptions));
        await tap(find.byType(BookingPrimaryButton));
        await check('stay-3', find.byType(BookingStepIndicator));
        await tap(find.byType(BookingPrimaryButton));
        await check('success', find.byType(BookingSuccessContent));
        final nav = Navigator.of(
          tester.element(find.byType(BookingSuccessContent)),
        );
        nav.popUntil((route) => route.isFirst);
        await tester.pumpAndSettle();
        await tap(find.byType(BookingEntryServiceCard));
        await check('daycare-1', find.byType(BookingStepIndicator));
        await tap(find.byType(BookingPrimaryButton));
        await check('daycare-2', find.byType(BookingStepIndicator));
        await tap(find.byType(BookingPrimaryButton));
        await check('daycare-confirm', find.byType(DaycareBookingSummaryCard));
      },
    );
  }
}
