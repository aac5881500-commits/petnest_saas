import 'daily_care_date_helper.dart';

class BookingCareEntryPolicy {
  const BookingCareEntryPolicy({
    this.medicationOneHour = true,
    this.serviceOneHour = true,
    this.dailyReportSameDay = true,
    this.revision = 0,
  });
  final bool medicationOneHour, serviceOneHour, dailyReportSameDay;
  final int revision;
  factory BookingCareEntryPolicy.fromBooking(Map<String, dynamic>? booking) {
    final raw = booking?['careEntryPolicy'];
    final map = raw is Map ? raw : const {};
    return BookingCareEntryPolicy(
      medicationOneHour: true,
      serviceOneHour: true,
      dailyReportSameDay: map['dailyReportSameDay'] != false,
      revision: map['revision'] is num ? (map['revision'] as num).toInt() : 0,
    );
  }
  Map<String, bool> toMap() => {
    'medicationOneHour': medicationOneHour,
    'serviceOneHour': serviceOneHour,
    'dailyReportSameDay': dailyReportSameDay,
  };

  /// Compatibility flag now blocks future dates only; missed reports remain
  /// writable until the order is checked out/settled by the write-access guard.
  bool canFillDailyReport(DateTime recordDate, {DateTime? today}) =>
      !dailyReportSameDay ||
      !DailyCareDateHelper.dateOnly(recordDate).isAfter(
        DailyCareDateHelper.dateOnly(
          today ?? DailyCareDateHelper.todayInTaipei(),
        ),
      );
}
