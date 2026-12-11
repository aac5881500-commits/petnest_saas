part of 'room_dashboard_page.dart';

extension _RoomDashboardPageData on _RoomDashboardPageState {
  String get _layoutKey =>
      'roomWorkbenchLayout:${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}:${widget.shopId}';

  String _actionKey(String roomId) => '$roomId|$dateStr';

  bool get _reportsOn => _lastReport?.settingEnabled == true;

  _DashRoom _buildRow({
    required Map<String, dynamic> room,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required DailyCareReportCenterSnapshot? report,
  }) {
    final String roomId = (room['id'] ?? '').toString();
    final List<RoomDayBookingChoice> dayBookings = activeBookingsOnRoomDay(
      bookings: _bookingChoices(bookings),
      roomId: roomId,
      day: selectedDate,
      occupancies: occupancies,
    );
    final RoomDayBookingChoice? display = preferredRoomDayBooking(dayBookings);
    final _BookingHit hit = _BookingHit(
      id: display?.id ?? '',
      data: display?.data,
    );
    final RoomDayStatus selectedDay = resolveRoomDayStatus(
      palette: roomPalette,
      date: selectedDate,
      today: DateTime.now(),
      room: Map<String, dynamic>.from(room),
      calendarStatus: (calendarStatus['$roomId|$dateStr'] ?? '').toString(),
      booking: hit.data,
    );
    final String label = selectedDay.presentation.label;
    int pending = 0;
    if (report != null && report.settingEnabled && hit.id.isNotEmpty) {
      pending = report.items
          .where(
            (DailyCareReportCenterItem item) =>
                item.bookingId == hit.id && !item.isCompleted,
          )
          .length;
    }
    return _DashRoom(
      room: room,
      label: label,
      presentation: selectedDay.presentation,
      booking: hit.data,
      bookingId: hit.id,
      dayBookings: dayBookings,
      pendingSessions: pending,
    );
  }

  int _count(List<_DashRoom> rows, String label) {
    return rows.where((_DashRoom row) => row.label == label).length;
  }

  int _compareRooms(Map<String, dynamic> a, Map<String, dynamic> b) {
    final int type = naturalCompare(
      (a['roomTypeName'] ?? a['roomTypeId'] ?? '').toString(),
      (b['roomTypeName'] ?? b['roomTypeId'] ?? '').toString(),
    );
    if (type != 0) {
      return type;
    }
    return naturalCompare(
      (a['name'] ?? '').toString(),
      (b['name'] ?? '').toString(),
    );
  }

  Map<String, dynamic>? _bookingOnDate({
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required String roomId,
    required DateTime day,
  }) {
    return preferredRoomDayBooking(
      activeBookingsOnRoomDay(
        bookings: _bookingChoices(bookings),
        roomId: roomId,
        day: day,
        occupancies: occupancies,
      ),
    )?.data;
  }

  DateTime? _asDate(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is DateTime) {
      return raw;
    }
    return null;
  }

  String _stayRange(Map<String, dynamic> data) {
    final DateTime? start = _asDate(data['startDate']);
    final DateTime? end = _asDate(data['endDate']);
    if (start == null || end == null) {
      return '';
    }
    return '${DateFormat('MM/dd').format(start)} - ${DateFormat('MM/dd').format(end)}';
  }

  String _petNames(Map<String, dynamic>? booking) {
    if (booking == null) {
      return '';
    }
    final Object? names = booking['petNames'] ?? booking['petName'];
    if (names is List) {
      return names
          .map((Object? value) => value.toString().trim())
          .where((String value) => value.isNotEmpty)
          .join('、');
    }
    if (names is String && names.trim().isNotEmpty) {
      return names.trim();
    }
    final Object? pets = booking['pets'];
    if (pets is List) {
      return pets
          .map((Object? value) {
            if (value is Map) {
              return (value['name'] ?? '').toString().trim();
            }
            return value.toString().trim();
          })
          .where((String value) => value.isNotEmpty)
          .join('、');
    }
    return '';
  }
}
