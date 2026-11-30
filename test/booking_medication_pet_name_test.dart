import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/booking_medication_task.dart';

void main() {
  test('多種藥保留完整名稱，並依各自的藥品 ID 對應結果', () {
    final booking = {
      'medication': {
        'state': 'confirmed',
        'request': {
          'medicines': [
            {'id': 'm0', 'type': 'oral'},
            {'id': 'm1', 'type': 'topical'},
            {'id': 'm2', 'type': 'eye'},
            {'id': 'm3', 'type': 'supplement'},
          ],
        },
        'tasks': [
          {
            'id': 't0',
            'scheduledAt': '2026-12-01T10:00:00+08:00',
            'result': 'partial',
            'medicineIds': ['m0', 'm1', 'm2', 'm3'],
            'medicineResults': {
              'm0': 'done',
              'm1': 'failed',
              'm2': 'skipped',
              'm3': 'done',
            },
          },
        ],
      },
    };
    final task = BookingMedicationTask.fromBooking(booking).single;
    expect(task.types, '口服藥、擦藥、點眼藥、保健品');
    expect(task.medicineOutcomes, [
      (name: '口服藥', result: 'done'),
      (name: '擦藥', result: 'failed'),
      (name: '點眼藥', result: 'skipped'),
      (name: '保健品', result: 'done'),
    ]);
  });

  test('medicine preference name never replaces booking pet identity', () {
    final tasks = BookingMedicationTask.fromBooking({
      'pets': [
        {'petId': 'pet1', 'name': 'QA貓咪'},
      ],
      'medication': {
        'state': 'confirmed',
        'request': {
          'preferences': [
            {'petId': 'pet1', 'name': 'QA口服藥'},
          ],
          'medicines': [
            {'id': 'm0', 'type': 'oral'},
          ],
        },
        'tasks': [
          {
            'id': 't0',
            'petId': 'pet1',
            'medicineIds': ['m0'],
            'scheduledAt': '2026-11-24T01:00:00Z',
            'result': 'failed',
          },
        ],
      },
    });
    expect(tasks.single.pet, 'QA貓咪');
    expect(tasks.single.types, '口服藥');
    expect(tasks.single.resultLabel, '未成功');
  });
}
