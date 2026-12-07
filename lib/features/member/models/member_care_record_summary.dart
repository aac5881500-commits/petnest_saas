import '../../../core/models/booking_medication_task.dart';
import '../../../core/models/booking_service_task.dart';

/// Completed/attempted customer-visible activity, excluding unrecorded schedules.
class MemberCareRecordSummary {
  MemberCareRecordSummary(Map<String, dynamic> booking) {
    final dates = <DateTime>[];
    for (final task in BookingServiceTask.fromBooking(booking)) {
      if (task.pending) continue;
      hasServices = true;
      dates.add(task.actualAt ?? task.scheduledAt);
    }
    for (final task in BookingMedicationTask.fromBooking(booking)) {
      if (task.actualAt == null &&
          !task.finished &&
          !{
            'done',
            'failed',
            'skipped',
            'partial',
            'mixed',
          }.contains(task.result)) {
        continue;
      }
      hasMedication = true;
      dates.add(task.actualAt ?? task.scheduledAt);
    }
    dates.sort();
    latestAt = dates.lastOrNull;
  }
  bool hasServices = false, hasMedication = false;
  DateTime? latestAt;
  bool get hasRecords => hasServices || hasMedication;
}
