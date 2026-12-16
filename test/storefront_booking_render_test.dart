import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/core/models/daycare_plan_model.dart';
import 'package:petnest_saas/core/models/daycare_settings_model.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/theme/petnest_app_theme.dart';
import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/booking/pages/booking_success_page.dart';
import 'package:petnest_saas/features/booking/widgets/booking_success_content.dart';
import 'package:petnest_saas/features/shop/pages/shop_daycare_booking_page.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_appearance_scope.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_arrival_layout.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_date_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_pet_section.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_step_widgets.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_room_type_options.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_summary_helper.dart';
import 'package:petnest_saas/features/shop/widgets/booking/daycare_booking_summary_card.dart';

const shopName = 'PetNest 貓咪旅店';
const pets = [
  {'petId': 'mochi', 'name': '麻糬', 'type': 'cat'},
];
const appearance = BookingPageAppearance(
  style: 'original',
  suiteColorMode: 'frontend',
  calendarColorMode: 'page',
);
final arrival = DateTime(2027, 2, 15);
final departure = DateTime(2027, 2, 17);
const room = {
  'id': 'forest',
  'roomTypeId': 'forest',
  'name': '森林套房',
  'price': 1200,
  'capacity': 2,
  'availableRooms': 2,
  'published': true,
};
const plan = DaycarePlanModel(
  id: 'day',
  name: '日間陪伴',
  includedMinutes: 120,
  basePrice: 200,
  extraBillingMinutes: 30,
  extraBillingPrice: 100,
  extraPetPrice: 100,
  maxBaseCharge: 1000,
  enabled: true,
);

Widget stayStep(
  HomeThemeModel theme,
  int step, {
  BookingPageAppearance activeAppearance = appearance,
  VoidCallback? onNext,
  VoidCallback? onCalendar,
  VoidCallback? onPet,
  bool hasDates = true,
  bool hasPet = true,
}) {
  final content = step == 1
      ? BookingArrivalLayout(
          style: activeAppearance.style,
          shopName: shopName,
          hasDates: hasDates,
          petCount: hasPet ? 1 : 0,
          dateLabel: hasDates ? '2/15 → 2/17・2 晚' : '尚未選擇入住與退房日',
          dateSection: BookingDateSection(
            shopName: shopName,
            bookingEnabled: true,
            theme: theme,
            startDate: hasDates ? arrival : null,
            endDate: hasDates ? departure : null,
            nights: hasDates ? 2 : 0,
            onOpenCalendar: onCalendar ?? () {},
          ),
          petsSection: BookingPetSection(
            shopId: 'example',
            enabled: hasDates,
            disabledHint: '請先選擇入住與退房日期，再選擇貓咪。',
            selectedPetIds: hasPet ? const ['mochi'] : const [],
            onPetsLoaded: (_) {},
            onTogglePet: (_, _) => onPet?.call(),
            theme: theme,
            petsStream: Stream.value(pets),
            isLoggedIn: true,
          ),
          reminder: const SizedBox.shrink(),
          campaign: const SizedBox.shrink(),
          calendar: const SizedBox.shrink(),
        )
      : step == 2
      ? BookingRoomTypeOptions(
          roomTypes: const [room],
          petCount: 1,
          theme: theme,
          selectedRoomTypeId: 'forest',
          onSelect: (_) {},
        )
      : BookingSummaryHelper.buildSummary(
          theme: theme,
          startDateText: '2027/02/15',
          endDateText: '2027/02/17',
          nights: 2,
          selectedPetIds: const ['mochi'],
          pets: pets,
          selectedRoomType: room,
          totalPrice: 2400,
          selectedTimeAddon: null,
          selectedValueServices: const [],
          selectedCustomServices: const {},
          selectedDailyTimedServices: const {},
          addonData: const {},
        );
  return BookingAppearanceScope(
    appearance: activeAppearance,
    frontendTheme: theme,
    child: Scaffold(
      appBar: AppBar(title: const Text('我要預約')),
      body: Column(
        children: [
          BookingStepIndicator(currentStep: step, theme: theme),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: content,
            ),
          ),
          BookingStickyBar(
            theme: theme,
            child: BookingPrimaryButton(
              theme: theme,
              label: step == 1
                  ? '下一步：選擇房型'
                  : step == 2
                  ? '下一步：確認費用'
                  : '下一步：填寫資料',
              enabled: step != 1 || (hasDates && hasPet),
              onPressed: onNext ?? () {},
            ),
          ),
        ],
      ),
    ),
  );
}

Widget daycare(Map<String, dynamic> shop, {int step = 3}) =>
    ShopDaycareBookingPage(
      shopId: 'example',
      shop: shop,
      settings: const DaycareSettingsModel(
        enabled: true,
        serviceName: '安親預約',
        allowCoupon: true,
        plans: [plan],
      ),
      skipRemoteLoads: true,
      debugLoggedIn: true,
      debugInitialStep: step,
      debugDate: arrival,
      debugDropOff: '09:00',
      debugPickUp: '17:00',
      debugPlan: plan,
      debugSelectedPetIds: const ['mochi'],
      debugPetsStream: Stream.value(pets),
    );

Future<void> loadFonts() async {
  for (final e in {
    'jfOpenHuninn': 'assets/fonts/jf-openhuninn-2.1.ttf',
    'NotoSansTC': 'assets/fonts/NotoSansTC-VariableFont_wght.ttf',
    'Roboto': 'assets/fonts/NotoSansTC-VariableFont_wght.ttf',
    'NotoSerifTC': 'assets/fonts/NotoSerifTC-VariableFont_wght.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  }.entries) {
    await (FontLoader(e.key)..addFont(rootBundle.load(e.value))).load();
  }
}

void main() {
  for (final palette in {'orange': 0xffb45309, 'green': 0xff20573b}.entries) {
    testWidgets('booking surfaces use the ${palette.key} shop theme', (
      tester,
    ) async {
      final output = Platform.environment['STOREFRONT_RENDER_DIR'];
      if (output != null) await tester.runAsync(loadFonts);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final home = HomeThemeModel.modernDefault.copyWith(
        primaryColorValue: palette.value,
        cardColorValue: 0xffffffff,
        backgroundColorValue: palette.key == 'orange' ? 0xfffff8ef : 0xfff3f8f4,
        cardBorderColorValue: palette.key == 'orange' ? 0xffe2cbb3 : 0xffcadaca,
        textColorValue: palette.key == 'orange' ? 0xff503b2a : 0xff213a2c,
        buttonBackgroundColorValue: null,
      );
      final tokens = ShopFrontendTheme.fromHome(home);
      final base = PetNestAppTheme.build();
      final readableTheme = base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: 'NotoSansTC'),
        primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'NotoSansTC'),
        appBarTheme: base.appBarTheme.copyWith(
          titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
            fontFamily: 'NotoSansTC',
          ),
        ),
      );
      final shop = {
        'name': shopName,
        'homeAppearance': {
          'layout': 'modern',
          'modern': {'themeColors': home.toMap()},
          'bookingPage': appearance.toMap(),
        },
      };
      expect(
        BookingArrivalLayout.themeFor(
          appearance.style,
          appearance: appearance,
          originalTheme: home,
        ).cardColor,
        home.cardColor,
      );
      for (final page in ['stay-1', 'stay-3', 'success', 'daycare-confirm']) {
        final key = GlobalKey();
        final (child, probe) = switch (page) {
          'stay-1' => (stayStep(home, 1), find.byType(BookingDateSection)),
          'stay-3' => (stayStep(home, 3), find.byType(BookingPrimaryButton)),
          'success' => (
            BookingSuccessPage(
              shopId: 'example',
              shopName: shopName,
              appearance: appearance,
              startDate: arrival,
              endDate: departure,
              petCount: 1,
              roomTypeName: '森林套房',
              totalPrice: 2400,
            ),
            find.byType(BookingSuccessContent),
          ),
          _ => (daycare(shop), find.byType(DaycareBookingSummaryCard)),
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: readableTheme,
            home: StorefrontThemeFrame(
              shopId: 'example',
              theme: tokens,
              child: RepaintBoundary(key: key, child: child),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: page);
        expect(probe, findsOneWidget, reason: page);
        final actual = Theme.of(tester.element(probe)).colorScheme;
        expect(actual.primary, tokens.buttonColor, reason: page);
        expect(actual.surface, tokens.cardColor, reason: page);
        if (output != null) {
          await tester.runAsync(() async {
            final image =
                await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            try {
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory(output).create(recursive: true);
              await File(
                '$output/$page-${palette.key}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
            } finally {
              image.dispose();
            }
          });
        }
      }
    });
  }
}
