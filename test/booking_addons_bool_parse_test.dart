// 檔案名稱：test/booking_addons_bool_parse_test.dart
// 功能說明：預約加值服務布林解析的單元測試（bool 維持原值）

import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/booking/booking_addons_helper.dart';

void main() {
  test('正常入退房自動補齊，舊的正常方案不重複列出', () {
    final choices = BookingAddonsHelper.timeChoices([
      {'label': '正常入住', 'price': 0},
      {'label': '正常退房', 'price': 0},
      {'label': '09:00 入住', 'price': 200},
      {'label': '21:00 退房', 'price': 300},
    ]);
    expect(BookingAddonsHelper.timeChoices(null), hasLength(2));
    expect(choices.map((item) => item['label']), [
      '正常入住',
      '正常退房',
      '09:00 入住',
      '21:00 退房',
    ]);
    expect(BookingAddonsHelper.isDepartureTimeAddon(choices[1]), isTrue);
    expect(BookingAddonsHelper.isTimeChoiceSelected(null, choices[1]), isTrue);
    expect(BookingAddonsHelper.selectTimeAddon(choices[1]), isNull);
    expect(BookingAddonsHelper.selectTimeAddon(choices[3]), choices[3]);
    expect(
      BookingAddonsHelper.isTimeChoiceSelected(choices[3], choices[1]),
      isFalse,
    );
  });

  test('晚間入住與退房分開分類，並各自帶入訂單', () {
    final arrival = {
      'label': '21:00 - 22:00 入住',
      'timeKind': 'arrival',
      'price': 300,
      'desc': '退房時間另選',
    };
    final departure = {
      'label': '21:00 - 22:00 退房',
      'timeKind': 'departure',
      'price': 200,
    };
    expect(BookingAddonsHelper.isDepartureTimeAddon(arrival), isFalse);
    expect(BookingAddonsHelper.isDepartureTimeAddon(departure), isTrue);
    final addons = BookingAddonsHelper.buildAddonsData(
      selectedTimeAddon: arrival,
      selectedDepartureAddon: departure,
      selectedValueServices: [],
      selectedCustomServices: {},
      selectedDailyTimedServices: {},
      addonData: null,
      selectedPetIds: [],
      pets: [],
    );
    expect(addons.map((item) => item['timeKind']), ['arrival', 'departure']);
    expect(addons.map((item) => item['price']), [300, 200]);
  });

  group('BookingAddonsHelper.parseBool', () {
    test('bool 維持原值', () {
      expect(BookingAddonsHelper.parseBool(true), isTrue);
      expect(BookingAddonsHelper.parseBool(false), isFalse);
    });

    test('num 0 為 false、非 0 為 true', () {
      expect(BookingAddonsHelper.parseBool(0), isFalse);
      expect(BookingAddonsHelper.parseBool(1), isTrue);
      expect(BookingAddonsHelper.parseBool(2), isTrue);
    });

    test('字串 true/1 與 false/0', () {
      expect(BookingAddonsHelper.parseBool('true'), isTrue);
      expect(BookingAddonsHelper.parseBool('1'), isTrue);
      expect(BookingAddonsHelper.parseBool('false'), isFalse);
      expect(BookingAddonsHelper.parseBool('0'), isFalse);
    });

    test('欄位不存在或型別無法辨識時用 fallback', () {
      expect(BookingAddonsHelper.parseBool(null), isFalse);
      expect(BookingAddonsHelper.parseBool(null, fallback: true), isTrue);
      expect(BookingAddonsHelper.parseBool(<String, dynamic>{}), isFalse);
    });
  });

  group('BookingAddonsHelper.selectedItemCount', () {
    test('沒有任何加值服務為 0', () {
      expect(
        BookingAddonsHelper.selectedItemCount(
          selectedTimeAddon: null,
          selectedValueServices: const <Map<String, dynamic>>[],
          selectedCustomServices: const <String, List<String>>{},
          selectedDailyTimedServices:
              const <String, Map<String, Map<String, List<String>>>>{},
        ),
        0,
      );
    });

    test('時間加購、客製服務、每日分時段各算一項', () {
      expect(
        BookingAddonsHelper.selectedItemCount(
          selectedTimeAddon: const <String, dynamic>{'label': '提早入住'},
          selectedValueServices: const <Map<String, dynamic>>[],
          selectedCustomServices: const <String, List<String>>{
            '剪指甲': <String>['pet1'],
          },
          selectedDailyTimedServices:
              <String, Map<String, Map<String, List<String>>>>{
                'feed': <String, Map<String, List<String>>>{
                  'pet1': <String, List<String>>{
                    '2026-09-02': <String>['am'],
                  },
                },
              },
        ),
        3,
      );
    });
  });

  test('enabled 為 0 時不加值時間選項不算開啟', () {
    expect(BookingAddonsHelper.parseBool(0), isFalse);
    expect(BookingAddonsHelper.parseBool(1), isTrue);
  });
}
