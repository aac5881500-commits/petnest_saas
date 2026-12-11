import 'package:cloud_firestore/cloud_firestore.dart';
import 'daily_care_date_helper.dart';
import 'booking_kind.dart';

/// Physical departure is independent of whether the account has been cleared.
class StayServiceEnd {
  static DateTime? date(Map<String, dynamic> booking) {
    if (BookingKind.isDaycare(booking)) return null;
    final raw = booking['checkOutAt'] ?? booking['checkedOutAt'];
    final instant = raw is Timestamp
        ? raw.toDate()
        : raw is DateTime
        ? raw
        : raw is String
        ? DateTime.tryParse(raw)
        : null;
    return instant == null
        ? null
        : DailyCareDateHelper.calendarDateInTaipei(instant);
  }

  static bool endedOnDay(Map<String, dynamic> booking, DateTime day) {
    if (BookingKind.isDaycare(booking)) return false;
    final end = date(booking);
    if (end != null) {
      return !DateTime(day.year, day.month, day.day).isBefore(end);
    }
    return booking['stayRoomReleased'] == true ||
        const ['checked_out', 'completed'].contains(booking['status']);
  }
}
