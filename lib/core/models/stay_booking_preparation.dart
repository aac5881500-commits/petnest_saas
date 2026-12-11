import 'package:cloud_firestore/cloud_firestore.dart';
import 'daily_care_date_helper.dart';

/// Read-only checks for the next owner action before arrival.
class StayBookingPreparation {
  /// Stay dates are compared as Taipei calendar days, not device-local days.
  static bool arrivalDateReached(
    Map<String, dynamic> booking, {
    DateTime? now,
  }) {
    final raw = booking['startDate'];
    DateTime? day;
    if (raw is Timestamp || raw is DateTime) {
      final instant = raw is Timestamp ? raw.toDate() : raw as DateTime;
      day = DailyCareDateHelper.calendarDateInTaipei(instant);
    } else if (raw is String) {
      final date = RegExp(
        r'^([0-9]{4})[-/]([0-9]{2})[-/]([0-9]{2})$',
      ).firstMatch(raw);
      if (date != null) {
        day = DateTime(
          int.parse(date[1]!),
          int.parse(date[2]!),
          int.parse(date[3]!),
        );
      } else {
        final instant = DateTime.tryParse(raw);
        if (instant != null) {
          day = DailyCareDateHelper.calendarDateInTaipei(instant);
        }
      }
    }
    return day != null && !day.isAfter(DailyCareDateHelper.todayInTaipei(now));
  }

  static bool needsRoom(Map<String, dynamic> booking) =>
      booking['status'] == 'confirmed' &&
      (booking['assignStatus'] != 'assigned' ||
          '${booking['roomId'] ?? ''}'.trim().isEmpty ||
          '${booking['roomName'] ?? ''}'.trim().isEmpty);

  static bool needsMedicationReview(Map<String, dynamic> booking) {
    final raw = booking['medication'];
    final medication = raw is Map ? raw : const {};
    if (const {
      'confirmed',
      'declined',
      'cancelled',
    }.contains(medication['state'])) {
      return false;
    }
    if (const {
      'pending_shop',
      'pending_customer',
    }.contains(medication['state'])) {
      return true;
    }
    final request = medication['request'] ?? booking['medicationRequest'];
    if (request is! Map) return false;
    return [
      'preferences',
      'medicines',
    ].any((key) => request[key] is List && (request[key] as List).isNotEmpty);
  }
}
