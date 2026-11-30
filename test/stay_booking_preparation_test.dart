import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/stay_booking_preparation.dart';

void main() {
  test('確認後未分房才提醒，已安排或訂單已結束不提醒', () {
    final b = <String, dynamic>{'status': 'confirmed'};
    expect(StayBookingPreparation.needsRoom(b), isTrue);
    b.addAll({'assignStatus': 'assigned', 'roomId': 'r', 'roomName': 'A01'});
    expect(StayBookingPreparation.needsRoom(b), isFalse);
    b['roomName'] = '';
    expect(StayBookingPreparation.needsRoom(b), isTrue);
    for (final status in ['pending', 'checked_in', 'cancelled', 'completed']) {
      b['status'] = status;
      expect(StayBookingPreparation.needsRoom(b), isFalse);
    }
  });
  test('只有待核對需求阻擋入住，無用藥及已處理需求不阻擋', () {
    expect(StayBookingPreparation.needsMedicationReview({}), isFalse);
    for (final state in ['pending_shop', 'pending_customer']) {
      expect(
        StayBookingPreparation.needsMedicationReview({
          'medication': {'state': state},
        }),
        isTrue,
      );
    }
    for (final state in ['confirmed', 'declined', 'cancelled']) {
      expect(
        StayBookingPreparation.needsMedicationReview({
          'medication': {
            'state': state,
            'request': {
              'preferences': [
                {'petId': 'p'},
              ],
            },
          },
        }),
        isFalse,
      );
    }
    expect(
      StayBookingPreparation.needsMedicationReview({
        'medicationRequest': {
          'preferences': [
            {'petId': 'p'},
          ],
        },
      }),
      isTrue,
    );
    expect(
      StayBookingPreparation.needsMedicationReview({
        'medicationRequest': {'preferences': []},
      }),
      isFalse,
    );
  });
}
