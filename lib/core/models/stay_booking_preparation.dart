/// Read-only checks for the next owner action before arrival.
class StayBookingPreparation {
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
