import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_service_task.dart';
import 'package:petnest_saas/features/member/models/member_care_record_summary.dart';

Map<String, dynamic> medication(String result) => {
  'medication': {
    'state': 'confirmed',
    'tasks': [
      {
        'id': 'med-1',
        'petId': 'cat',
        'scheduledAt': '2026-12-05T09:00:00+08:00',
        'result': result,
      },
    ],
  },
};
Map<String, dynamic> serviceBooking() => {
  'pets': [
    {'petId': 'cat', 'name': '喵喵'},
  ],
  'addons': [
    {
      'type': 'daily_timed',
      'serviceId': 'play',
      'name': '陪玩',
      'selections': [
        {
          'petId': 'cat',
          'petName': '喵喵',
          'dates': [
            {
              'date': '2026-12-05',
              'slotIds': ['am'],
              'slotLabels': ['10:00'],
            },
          ],
        },
      ],
    },
  ],
};
void main() {
  test(
    'unrecorded medication and play schedules do not masquerade as history',
    () {
      expect(
        MemberCareRecordSummary(medication('pending')).hasRecords,
        isFalse,
      );
      expect(MemberCareRecordSummary(serviceBooking()).hasRecords, isFalse);
      expect(MemberCareRecordSummary({}).latestAt, isNull);
    },
  );
  test('medication-only attempted results are included without daily care', () {
    for (final result in ['done', 'failed', 'skipped', 'partial', 'mixed']) {
      final summary = MemberCareRecordSummary(medication(result));
      expect(summary.hasMedication, isTrue);
      expect(summary.hasServices, isFalse);
      expect(summary.latestAt, DateTime.parse('2026-12-05T09:00:00+08:00'));
    }
  });
  test(
    'play-only records are included and actual execution time orders history',
    () {
      final booking = serviceBooking();
      final task = BookingServiceTask.fromBooking(booking).single;
      booking['careServiceRecords'] = {
        task.id: {
          'scheduledAt': task.scheduledAt.toIso8601String(),
          'actualAt': '2026-12-05T10:10:00+08:00',
          'result': 'done',
        },
      };
      final summary = MemberCareRecordSummary(booking);
      expect(summary.hasServices, isTrue);
      expect(summary.hasMedication, isFalse);
      expect(summary.latestAt, DateTime.parse('2026-12-05T10:10:00+08:00'));
      booking.addAll(medication('done'));
      final mixed = MemberCareRecordSummary(booking);
      expect(mixed.hasServices && mixed.hasMedication, isTrue);
      expect(mixed.latestAt, summary.latestAt);
    },
  );
  test(
    'unmatched stale service records are not shown for another schedule',
    () {
      final booking = serviceBooking();
      booking['careServiceRecords'] = {
        'stale': {'result': 'done'},
      };
      expect(MemberCareRecordSummary(booking).hasRecords, isFalse);
    },
  );
}
