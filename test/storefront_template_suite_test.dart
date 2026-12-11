import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/about_page_setting.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/environment_presentation.dart';
import 'package:petnest_saas/core/models/home_appearance_preset.dart';
import 'package:petnest_saas/core/models/pre_arrival_guide_model.dart';
import 'package:petnest_saas/core/models/room_intro_appearance.dart';
import 'package:petnest_saas/core/models/storefront_template_suite.dart';
import 'package:petnest_saas/core/services/storefront_template_service.dart';

void main() {
  test(
    'new booking defaults follow the shop while saved documents retain their palettes',
    () {
      for (final value in [
        const BookingPageAppearance(),
        BookingPageAppearance.fromShop({}),
      ]) {
        expect(value.suiteColorMode, 'frontend');
        expect(value.calendarColorMode, 'page');
      }
      BookingPageAppearance saved(Map<String, dynamic> fields) =>
          BookingPageAppearance.fromShop({
            'homeAppearance': {'bookingPage': fields},
          });
      final old = saved({'style': 'editorial'});
      expect(old.suiteColorMode, 'template');
      expect(old.calendarColorMode, 'template');
      expect(
        saved({
          'looks': {
            'editorial': {'primary': 0xff112233},
          },
        }).suiteColorMode,
        'custom',
      );
      final custom = saved({
        'suiteColorMode': 'template',
        'calendarColorMode': 'custom',
      });
      expect(custom.suiteColorMode, 'template');
      expect(custom.calendarColorMode, 'custom');
    },
  );

  test('only explicitly applied templates manage downstream page settings', () {
    expect(
      StorefrontTemplateSuite.activeId({
        'homeAppearance': {
          'modern': {'appearancePresetId': 'catDiary'},
          'bookingPage': {'style': 'boutique'},
        },
      }),
      isNull,
    );
    expect(StorefrontTemplateSuite.suites.keys.toSet(), {
      for (final preset in [
        ...homeAppearancePresets,
        ...legacyHomeAppearancePresets,
      ])
        preset.id,
    });
  });

  for (final preset in [
    ...homeAppearancePresets,
    ...legacyHomeAppearancePresets,
  ]) {
    test('${preset.id} uses layouts understood by every page editor', () {
      final suite = preset.suite;
      final shop = suite.shopWrite(preset.id, {
        'homeAppearance': {
          'modern': {'bannerTitle': '旅館標題'},
        },
      });
      expect(StorefrontTemplateSuite.activeId(shop), preset.id);
      expect(shop['homeAppearance']['modern']['bannerTitle'], '旅館標題');
      final booking = BookingPageAppearance.fromShop(shop);
      expect(booking.style, suite.bookingStyle);
      expect(booking.serviceStyle, suite.serviceStyle);
      expect(booking.calendarStyle, suite.calendars.first);
      expect(booking.suiteColorMode, 'frontend');
      expect(booking.calendarColorMode, 'page');
      expect(
        BookingPageAppearance.calendarStyles.keys,
        containsAll(suite.calendars),
      );
      expect(suite.calendars.length, inInclusiveRange(2, 3));
      final rooms = RoomIntroAppearance.fromShop(shop);
      expect(rooms.list.layout, suite.rooms);
      expect(rooms.detail.layout, suite.roomDetail);
      final env = EnvironmentPresentation.fromMap(
        shop['environmentIntro']['environmentPresentation'],
      );
      expect(env.preset, suite.environment);
      expect(AboutPageSetting.fromShop(shop).layout, suite.about);
      expect(
        DailyCareSettingModel.fromMap(shop['dailyCareSetting']).cardRadius,
        greaterThan(0),
      );
      expect(
        StorefrontTemplateSuite.storeFields['appearancePreset'],
        'followShop',
      );
      expect(
        shop['homeAppearance']['bookingPage'],
        isNot(contains('heroImage')),
      );
      expect(shop['dailyCareSetting'], isNot(contains('enabled')));
      expect(
        StorefrontTemplateSuite.matchesFields(shop, suite.shopFields),
        isTrue,
      );

      final updated = suite.restoreBooking(
        const BookingPageAppearance(
          reminderTitle: '特殊需求',
          note: '店家內容',
          heroImage: 'https://example.test/cat.jpg',
        ),
      );
      expect(updated.note, '店家內容');
      expect(updated.reminderTitle, '特殊需求');
      expect(updated.heroImage, 'https://example.test/cat.jpg');
      expect(
        StorefrontTemplateSuite.matchesFields(
          updated.toMap(),
          suite.bookingFields,
        ),
        isTrue,
      );
      expect(
        StorefrontTemplateSuite.matchesFields({
          ...updated.toMap(),
          'suiteColorMode': 'custom',
        }, suite.bookingFields),
        isFalse,
      );
    });
  }

  test(
    'guides retain original blocks, disabled state and inheritance on restore',
    () {
      final suite = StorefrontTemplateSuite.suites['catDiary']!;
      for (final type in ['accommodation', 'daycare']) {
        final created = StorefrontTemplateService.guideWrite(
          suite: suite,
          shopId: 'shop',
          serviceType: type,
          existing: null,
          uid: 'user',
        );
        expect(created['enabled'], isFalse);
        expect(created['inheritAccommodation'], isFalse);
        final blocks = [
          {
            'id': 'upload',
            'type': 'image',
            'imageUrl': 'uploaded.jpg',
            'sortOrder': 7,
            'futureField': true,
          },
          {
            'id': PreArrivalGuideModel.presentationBlockId,
            'type': 'text',
            'text': '店家文字',
          },
          ...(created['blocks'] as List),
        ];
        final existing = {
          ...created,
          'title': '自訂標題',
          'inheritAccommodation': true,
          'blocks': blocks,
        };
        final patch = StorefrontTemplateService.guideWrite(
          suite: suite,
          shopId: 'shop',
          serviceType: type,
          existing: existing,
          uid: 'owner',
        );
        expect(patch.keys.toSet(), {'blocks', 'updatedAt', 'updatedBy'});
        expect(patch['blocks'], hasLength(3));
        expect(
          (patch['blocks'] as List).take(2).toList(),
          blocks.take(2).toList(),
        );
        final reloaded = PreArrivalGuideModel.fromMap(
          shopId: 'shop',
          serviceType: type,
          data: {...existing, ...patch},
        );
        expect(reloaded.title, '自訂標題');
        expect(reloaded.inheritAccommodation, isTrue);
        expect(reloaded.enabled, isFalse);
        expect(reloaded.blocks, hasLength(2));
        expect(suite.matchesGuide(reloaded), isTrue);
      }
    },
  );
}
