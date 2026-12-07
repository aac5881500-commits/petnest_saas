/// New customer bookings only. Calendar dates are interpreted in Taiwan time.
class CustomerScheduleCutoff {
  static DateTime? instant(DateTime day, String label) {
    final match = RegExp(
      r'(?<!\d)([01]?\d|2[0-3]):([0-5]\d)(?!\d)',
    ).firstMatch(label);
    if (match == null) return null;
    return DateTime.utc(
      day.year,
      day.month,
      day.day,
      int.parse(match[1]!),
      int.parse(match[2]!),
    ).subtract(const Duration(hours: 8));
  }

  static bool passed(DateTime day, String label, {DateTime? now}) {
    final at = instant(day, label);
    return at != null && !at.isAfter((now ?? DateTime.now()).toUtc());
  }

  static DateTime? day(String value) =>
      DateTime.tryParse(value.replaceAll('/', '-'));
  static List<String> futureTimes(
    String date,
    Iterable<String> times, {
    DateTime? now,
  }) {
    final d = day(date);
    return d == null
        ? []
        : times.where((t) => !passed(d, t, now: now)).toList();
  }

  static List<({String service, String pet, String date, String slot})>
  expiredServices(
    Map<String, Map<String, Map<String, List<String>>>> selected,
    Map<String, dynamic>? settings, {
    DateTime? now,
  }) {
    final result = <({String service, String pet, String date, String slot})>[];
    final services = settings?['dailyTimedServices'];
    if (services is! List) return result;
    for (var i = 0; i < services.length; i++) {
      final service = services[i];
      if (service is! Map) continue;
      final id = (service['id'] ?? '').toString().trim();
      final name = (service['name'] ?? '').toString().trim();
      final key = id.isNotEmpty
          ? id
          : name.isNotEmpty
          ? 'daily_timed_$name'
          : 'daily_timed_$i';
      final slots = service['timeSlots'];
      if (slots is! List) continue;
      for (final pet in (selected[key] ?? {}).entries) {
        for (final date in pet.value.entries) {
          final d = day(date.key);
          if (d == null) continue;
          for (var j = 0; j < slots.length; j++) {
            final slot = slots[j];
            final rawId = slot is Map ? (slot['id'] ?? '').toString() : '';
            final slotId = rawId.trim().isEmpty ? 'slot_$j' : rawId;
            final label = slot is Map
                ? (slot['label'] ?? '').toString()
                : slot.toString();
            if (date.value.contains(slotId) && passed(d, label, now: now)) {
              result.add((
                service: key,
                pet: pet.key,
                date: date.key,
                slot: slotId,
              ));
            }
          }
        }
      }
    }
    return result;
  }

  static String? expiredMedication(
    Iterable<dynamic> preferences, {
    DateTime? now,
  }) {
    for (final p in preferences) {
      if (p is! Map || p['dates'] is! List) continue;
      for (final date in p['dates'] as List) {
        if (date is! Map) continue;
        final d = day('${date['date']}');
        if (d == null) continue;
        for (final t
            in date['times'] is List ? date['times'] as List : const []) {
          if (passed(d, '$t', now: now)) return '${date['date']} $t 已過，請調整用藥安排';
        }
      }
    }
    return null;
  }
}
