import '../utils/safe_parse.dart';

const medicationDiscountRule = '用藥協助費不參與活動優惠、優惠券或點數折抵，依用藥規則另行計費。';
const medicationDiscountListNotice = '用藥費不參與優惠・另行計費';

bool showMedicationDiscountNotice(Map<String, dynamic> booking) {
  final hasDiscount = [
    'discountAmount',
    'couponDiscountAmount',
    'pointAmount',
    'pointsDiscountAmount',
    'pointsDiscount',
  ].any((key) => SafeParse.parseMoney(booking[key]) > 0);
  final med = SafeParse.parseMap(booking['medication']);
  if (!hasDiscount ||
      med.isEmpty ||
      ['declined', 'cancelled'].contains(med['state'])) {
    return false;
  }
  final estimate = SafeParse.parseMap(med['estimate']);
  final amount = med['finalized'] == true
      ? med['finalAmount']
      : med['advanceAmount'] ?? med['agreedAmount'] ?? estimate['amount'];
  // A zero advance can still have a payable estimate for checkout billing.
  return SafeParse.parseMoney(amount) > 0 ||
      (med['finalized'] != true &&
          SafeParse.parseMoney(med['agreedAmount'] ?? estimate['amount']) > 0);
}
