import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/medication_discount_notice.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';

void main() {
  for (final field in [
    'discountAmount',
    'couponDiscountAmount',
    'pointAmount',
    'pointsDiscountAmount',
  ]) {
    test('用藥費搭配 $field 顯示排除優惠提醒', () {
      final booking = <String, dynamic>{
        field: 100,
        'medication': {'state': 'confirmed', 'advanceAmount': 900},
      };
      expect(showMedicationDiscountNotice(booking), isTrue);
      expect(
        bookingMedicationListSummary(booking),
        contains(medicationDiscountListNotice),
      );
    });
  }
  test('無優惠、零用藥費或已取消不誤顯示，退房收費估價也提醒', () {
    expect(
      showMedicationDiscountNotice({
        'medication': {'advanceAmount': 900},
      }),
      isFalse,
    );
    expect(
      showMedicationDiscountNotice({
        'discountAmount': 100,
        'medication': {
          'finalized': true,
          'finalAmount': 0,
          'advanceAmount': 900,
        },
      }),
      isFalse,
    );
    expect(
      showMedicationDiscountNotice({
        'discountAmount': 100,
        'medication': {'state': 'cancelled', 'advanceAmount': 900},
      }),
      isFalse,
    );
    expect(
      showMedicationDiscountNotice({
        'discountAmount': 100,
        'medication': {
          'advanceAmount': 0,
          'estimate': {'amount': 300},
        },
      }),
      isTrue,
    );
  });
}
