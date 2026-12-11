import 'booking_page_appearance.dart';
import 'daily_care_appearance_preset.dart';
import 'environment_presentation.dart';
import 'pre_arrival_appearance.dart';
import 'pre_arrival_guide_model.dart';

/// Only an explicit template application sets the marker. Legacy shops keep
/// their independently saved page settings until then.
class StorefrontTemplateSuite {
  const StorefrontTemplateSuite({
    required this.bookingStyle,
    required this.serviceStyle,
    required this.calendars,
    required this.rooms,
    required this.roomDetail,
    required this.environment,
    required this.about,
    required this.guide,
    required this.journal,
    this.presentation = 'sheet',
    this.density = 'comfortable',
  });

  final String bookingStyle,
      serviceStyle,
      rooms,
      roomDetail,
      environment,
      about,
      guide,
      journal,
      presentation,
      density;
  final List<String> calendars;
  static const marker = 'storefrontTemplateId';

  static const suites = <String, StorefrontTemplateSuite>{
    'creamOrange': StorefrontTemplateSuite(
      bookingStyle: 'cream',
      serviceStyle: 'cream',
      calendars: ['stay', 'classic', 'ribbon'],
      rooms: 'lodging',
      roomDetail: 'lodging',
      environment: 'warm',
      about: 'daylight',
      guide: 'packing',
      journal: 'bento',
    ),
    'catDiary': StorefrontTemplateSuite(
      bookingStyle: 'soft',
      serviceStyle: 'journal',
      calendars: ['journal', 'week', 'monthlist'],
      rooms: 'horizontal',
      roomDetail: 'panel',
      environment: 'photo',
      about: 'alternating',
      guide: 'timeline',
      journal: 'storybook',
      presentation: 'summary',
    ),
    'warm': StorefrontTemplateSuite(
      bookingStyle: 'editorial',
      serviceStyle: 'editorial',
      calendars: ['classic', 'stay', 'weekbands'],
      rooms: 'columns',
      roomDetail: 'sideBySide',
      environment: 'care',
      about: 'story',
      guide: 'minimal',
      journal: 'forest',
    ),
    'storybookCottage': StorefrontTemplateSuite(
      bookingStyle: 'house',
      serviceStyle: 'journal',
      calendars: ['week', 'journal'],
      rooms: 'carousel',
      roomDetail: 'panel',
      environment: 'warm',
      about: 'story',
      guide: 'timeline',
      journal: 'storybook',
    ),
    'classic': StorefrontTemplateSuite(
      bookingStyle: 'original',
      serviceStyle: 'original',
      calendars: ['classic', 'stay'],
      rooms: 'vertical',
      roomDetail: 'classic',
      environment: 'warm',
      about: 'classic',
      guide: 'classic',
      journal: 'classic',
      presentation: 'dialog',
    ),
    'minimal': StorefrontTemplateSuite(
      bookingStyle: 'minimal',
      serviceStyle: 'original',
      calendars: ['monthlist', 'classic'],
      rooms: 'horizontal',
      roomDetail: 'compact',
      environment: 'minimal',
      about: 'brief',
      guide: 'minimal',
      journal: 'minimal',
      density: 'compact',
    ),
    'booking': StorefrontTemplateSuite(
      bookingStyle: 'warm',
      serviceStyle: 'original',
      calendars: ['stay', 'weekbands'],
      rooms: 'comparison',
      roomDetail: 'tabs',
      environment: 'care',
      about: 'brief',
      guide: 'packing',
      journal: 'bento',
      presentation: 'summary',
    ),
    'brand': StorefrontTemplateSuite(
      bookingStyle: 'boutique',
      serviceStyle: 'premium',
      calendars: ['stay', 'ribbon'],
      rooms: 'lodging',
      roomDetail: 'sideBySide',
      environment: 'photo',
      about: 'boutique',
      guide: 'minimal',
      journal: 'magazine',
    ),
  };

  static String? activeId(Map<String, dynamic>? shop) {
    final home = shop?['homeAppearance'];
    final id = home is Map ? home[marker] : null;
    return id is String && suites.containsKey(id) ? id : null;
  }

  BookingPageAppearance get booking => BookingPageAppearance(
    style: bookingStyle,
    serviceStyle: serviceStyle,
    calendarStyle: calendars.first,
    calendarPresentation: presentation,
    calendarDensity: density,
    suiteColorMode: 'frontend',
    calendarColorMode: 'page',
  );

  Map<String, dynamic> get bookingFields {
    final value = booking.toMap();
    return {
      for (final key in const [
        'style',
        'serviceStyle',
        'calendarStyle',
        'calendarPresentation',
        'calendarDensity',
        'suiteColorMode',
        'calendarColorMode',
        'narrow',
        'compact',
      ])
        key: value[key],
    };
  }

  BookingPageAppearance restoreBooking(BookingPageAppearance current) =>
      BookingPageAppearance.fromShop({
        'homeAppearance': {
          'bookingPage': {...current.toMap(), ...bookingFields},
        },
      });

  Map<String, dynamic> get shopFields {
    final daily = dailyCareAppearancePresets.firstWhere((p) => p.id == journal);
    final roomLook = {
      'fontFamily': '',
      'background': 'theme',
      'radius': daily.radius,
    };
    return {
      'homeAppearance': {
        'bookingPage': bookingFields,
        'roomIntro': {
          'list': {
            'layout': rooms,
            'spacing': 'standard',
            'buttonStyle': 'filled',
            'look': roomLook,
          },
          'detail': {
            'layout': roomDetail,
            'spacing': 'standard',
            'surface': 'theme',
            'look': roomLook,
          },
        },
        'aboutPage': {
          'layout': about,
          'appearance': {
            'fontSource': 'theme',
            'colorsSource': 'theme',
            'cardsSource': 'theme',
            'backgroundSource': 'theme',
            'coverLayout': 'auto',
            'storyLayout': 'auto',
            'sectionSpacing': 'auto',
          },
        },
      },
      'environmentIntro': {
        'environmentPresentation': {
          ...EnvironmentPresentation().applyPreset(environment).toMap(),
          'appearance': {
            'fontFamily': '',
            'backgroundMode': 'theme',
            'accentColor': null,
            'textColor': null,
            'cardColor': null,
            'secondaryTextColor': null,
            'backgroundColor': null,
          },
        },
      },
      'dailyCareSetting': {
        'journalTemplate': daily.template,
        'cardRadius': daily.radius,
        'cardPadding': daily.padding,
        'cardGap': daily.gap,
        'showCardBorder': daily.border,
        'pageBackgroundSource': 'system',
        'backgroundType': 'system',
      },
    };
  }

  static const storeFields = <String, dynamic>{
    'appearancePreset': 'followShop',
    'storeAppearance': {
      'pageBackgroundPreset': 'followShop',
      'cardBackgroundPreset': 'system',
      'cardBackgroundMode': 'solid',
      'primaryButtonPreset': 'brand',
      'secondaryButtonPreset': 'brand',
      'accentPreset': 'brand',
    },
  };

  static const guideAppearance = PreArrivalAppearance(
    colorMode: 'theme',
    fontFamily: 'theme',
  );

  bool matchesGuide(PreArrivalGuideModel value) =>
      value.style == guide &&
      matchesFields(value.appearance.toMap(), guideAppearance.toMap());

  /// Compare only style fields, ignoring shop content and independently stored data.
  static bool matchesFields(Object? actual, Map<String, dynamic> expected) {
    if (actual is! Map) return false;
    return expected.entries.every((entry) {
      final value = entry.value;
      return value is Map<String, dynamic>
          ? matchesFields(actual[entry.key], value)
          : actual[entry.key] == value;
    });
  }

  Map<String, dynamic> shopWrite(
    String presetId,
    Map<String, dynamic> homeDraft,
  ) {
    final fields = shopFields;
    return {
      ...homeDraft,
      ...fields,
      'homeAppearance': {
        ...?homeDraft['homeAppearance'] as Map?,
        ...fields['homeAppearance'] as Map,
        marker: presetId,
      },
    };
  }
}
