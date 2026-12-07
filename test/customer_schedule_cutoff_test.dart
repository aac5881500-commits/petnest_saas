import 'package:petnest_saas/features/medication/medication_widgets.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/customer_schedule_cutoff.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_appearance_scope.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addon_section.dart';

void main() {
  for (final customer in [true, false]) {
    testWidgets('medication filters per date only for customer=$customer', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic> draft = {};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingMedicationRequestSection(
                theme: HomeThemeModel.classicDefault,
                pets: const [
                  {'petId': 'p', 'name': '小米'},
                ],
                startDate: DateTime(2026, 12, 5),
                endDate: DateTime(2026, 12, 7),
                preventPastTimes: customer,
                currentTime: () => DateTime.parse('2026-12-05T21:00:00+08:00'),
                setting: const {
                  'enabled': true,
                  'types': ['topical'],
                  'mode': 'visit',
                  'price': 50,
                  'windows': [
                    {'start': '09:00', 'end': '23:00'},
                  ],
                },
                initial: const {},
                onChanged: (value) => draft = value,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      final dialog = find.byType(AlertDialog);
      Finder field(String value) =>
          find.descendant(of: dialog, matching: find.text(value));
      await tap(find.text('安排用藥'));
      await tap(field('時間'));
      tester
          .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
          .onChanged!('09:00');
      await tester.pumpAndSettle();
      await tap(field('日期'));
      final today = find.widgetWithText(FilterChip, '12/5（入住日）');
      expect(tester.widget<FilterChip>(today).onSelected == null, customer);
      await tap(field('時間'));
      tester
          .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
          .onChanged!('23:00');
      await tester.pumpAndSettle();
      await tap(field('用藥'));
      await tap(field('擦藥'));
      await tap(field('日期'));
      await tap(field('全選住宿日'));
      await tap(field('儲存安排'));
      expect(dialog, findsNothing);
      final dates = (draft['preferences'] as List).single['dates'] as List;
      expect(dates.first['times'], customer ? ['23:00'] : ['09:00', '23:00']);
      expect(dates.last['times'], ['09:00', '23:00']);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  final now = DateTime.parse('2026-12-05T21:00:00+08:00');
  test('Taiwan cutoff includes exact start, ranges and midnight', () {
    final day = DateTime(2026, 12, 5);
    expect(CustomerScheduleCutoff.passed(day, '21:00', now: now), isTrue);
    expect(
      CustomerScheduleCutoff.passed(day, '21:01 - 22:00', now: now),
      isFalse,
    );
    expect(
      CustomerScheduleCutoff.passed(DateTime(2026, 12, 6), '09:00', now: now),
      isFalse,
    );
    expect(
      CustomerScheduleCutoff.passed(
        day,
        '23:30',
        now: DateTime.parse('2026-12-06T00:00:00+08:00'),
      ),
      isTrue,
    );
  });
  test('common medication times filter each day independently', () {
    const times = ['09:00', '11:00', '21:30'];
    expect(CustomerScheduleCutoff.futureTimes('2026-12-05', times, now: now), [
      '21:30',
    ]);
    expect(
      CustomerScheduleCutoff.futureTimes('2026-12-06', times, now: now),
      times,
    );
    expect(
      CustomerScheduleCutoff.expiredMedication([
        {
          'dates': [
            {'date': '2026-12-06', 'times': times},
          ],
        },
      ], now: now),
      isNull,
    );
    expect(
      CustomerScheduleCutoff.expiredMedication([
        {
          'dates': [
            {
              'date': '2026-12-05',
              'times': ['09:00'],
            },
          ],
        },
      ], now: now),
      contains('已過'),
    );
  });
  for (final style in ['warm', 'cream']) {
    testWidgets(
      '$style slot expires while open, cleanup keeps tomorrow selection',
      (tester) async {
        var clock = now.subtract(const Duration(seconds: 1));
        final selected = <String, Map<String, Map<String, List<String>>>>{
          'play': {
            'p': {
              '2026-12-05': ['a'],
              '2026-12-06': ['a'],
            },
          },
        };
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingAppearanceScope(
                  appearance: BookingPageAppearance(style: style),
                  child: StatefulBuilder(
                    builder: (context, change) => BookingAddonSection(
                      preventPastTimes: true,
                      currentTime: () => clock,
                      showAddons: true,
                      addonLoading: false,
                      addonData: {
                        'enabled': true,
                        'dailyTimedServices': [
                          {
                            'id': 'play',
                            'name': '陪玩',
                            'price': 50,
                            'timeSlots': [
                              {'id': 'a', 'label': '21:00'},
                            ],
                          },
                        ],
                      },
                      selectedPetIds: const ['p'],
                      pets: const [
                        {'petId': 'p', 'name': '小米'},
                      ],
                      selectedTimeAddon: null,
                      selectedValueServices: const [],
                      selectedCustomServices: const {},
                      selectedDailyTimedServices: selected,
                      startDate: DateTime(2026, 12, 5),
                      endDate: DateTime(2026, 12, 7),
                      onToggleShowAddons: () {},
                      onSelectTimeAddon: (_) {},
                      onToggleValueService: (_) {},
                      onToggleCustomService: (_) {},
                      onToggleCustomPet: (_, _, _) {},
                      onDailyTimedServicesChanged: () => change(() {}),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final slots = find.widgetWithText(FilterChip, '21:00');
        expect(tester.widget<FilterChip>(slots.first).onSelected, isNotNull);
        clock = now;
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(slots.first).onSelected, isNull);
        expect(tester.widget<FilterChip>(slots.last).onSelected, isNotNull);
        expect(selected['play']!['p']!['2026-12-05'], ['a']);
        final clear = find.text('移除已過時段');
        await tester.ensureVisible(clear);
        await tester.pumpAndSettle();
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(selected['play']!['p']!.containsKey('2026-12-05'), isFalse);
        expect(selected['play']!['p']!['2026-12-06'], ['a']);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
