import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('customer storefront uses the shop palette and semantic colors', () {
    const shop = 'lib/features/shop';
    // Owner-only settings and tools have their own palette.
    const ownerFiles = {
      'appearance_category_bar.dart',
      'editable_home_section.dart',
      'frontend_navigation_panel.dart',
      'home_appearance_preset_strip.dart',
      'home_banner_display_settings.dart',
      'home_display_style_editor.dart',
      'home_layout_canvas.dart',
      'home_section_layout_option_card.dart',
      'modern_home_editor_preview.dart',
      'store_brand_editor_overlay.dart',
      'shared_entry_settings_card.dart',
      'store_brand_settings_card.dart',
      'booking_calendar_settings.dart',
      'store_banner_color_field.dart',
      'store_banner_template_picker.dart',
      'store_front_home_settings_section.dart',
      'store_home_settings_section.dart',
      'store_order_card.dart',
      'store_status_chip.dart',
      'store_pickup_check_dialog.dart',
      'store_promotion_card.dart',
    };
    final files = <File>{
      for (final dir in [
        'widgets/modern_home',
        'widgets/store',
        'widgets/booking',
        'pages/storefront',
        'navigation',
      ])
        ...Directory(
          '$shop/$dir',
        ).listSync(recursive: true).whereType<File>().where((file) {
          final name = file.uri.pathSegments.last;
          return name.endsWith('.dart') &&
              !ownerFiles.contains(name) &&
              !name.contains('_settings_panel') &&
              !name.endsWith('_editor.dart') &&
              !name.startsWith('store_admin_');
        }),
      ...Directory('$shop/pages').listSync().whereType<File>().where((file) {
        final name = file.uri.pathSegments.last;
        return (name.startsWith('shop_public') ||
                name.startsWith('shop_booking_') ||
                name.startsWith('shop_daycare_booking_') ||
                name.startsWith('shop_room_intro') ||
                name.startsWith('shop_room_comparison') ||
                name == 'room_type_detail_page.dart') &&
            !name.contains('settings') &&
            !name.contains('setting_page') &&
            !name.contains('appearance_page');
      }),
      for (final path in [
        '$shop/widgets/floating_contact_button.dart',
        '$shop/pages/services/shop_pet_service_booking_page.dart',
        '$shop/widgets/room/room_feature_tags.dart',
        '$shop/widgets/room/room_intro_list.dart',
        '$shop/widgets/room/room_type_detail_content.dart',
        'lib/features/booking/widgets/booking_success_content.dart',
        'lib/features/booking/pages/booking_success_page.dart',
      ])
        File(path),
    };
    final colors = RegExp(
      r'\bColors\.(?:blue|lightBlue|deepPurple|purple|indigo|teal)\w*|\bColor\s*\(\s*0[xX]',
    );
    final failures = <String>[];
    for (final file in files) {
      final name = file.uri.pathSegments.last;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].split('//').first;
        // Two room-card shadows use the same translucent black.
        if ((name == 'room_intro_list.dart' ||
                name == 'room_type_detail_content.dart') &&
            line.trim() == 'color: Color(0x15000000),' &&
            i > 0 &&
            lines[i - 1].contains('BoxShadow(')) {
          continue;
        }
        if (colors.hasMatch(line)) {
          failures.add('${file.path}:${i + 1} ${line.trim()}');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
