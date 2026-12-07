/// Read-only projection of the existing booking medication record.
class BookingMedicationTask {
  const BookingMedicationTask({
    required this.id,
    required this.pet,
    this.petId = '',
    required this.scheduledAt,
    required this.result,
    required this.finished,
    required this.types,
    this.actualAt,
    this.reviewLabel = '',
    this.earlyCheckout = false,
    this.medicineOutcomes = const [],
  });

  final String id, pet, petId, result, types;
  final String reviewLabel;
  final List<({String name, String result})> medicineOutcomes;
  final DateTime scheduledAt;
  final DateTime? actualAt;
  final bool finished;
  final bool earlyCheckout;

  static const advanceNotice = Duration(minutes: 15);

  String urgencyAt(DateTime now) {
    final remaining = scheduledAt.difference(now);
    if (remaining <= Duration.zero) return 'due';
    return remaining <= advanceNotice ? 'soon' : '';
  }

  static Map<String, dynamic> _map(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const {};
  static Iterable<Map<String, dynamic>> _list(Object? raw) =>
      raw is List ? raw.whereType<Map>().map(_map) : const [];

  static DateTime taipei(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 8));

  static String dateKey(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';
  static String timeLabel(DateTime instant) {
    final date = taipei(instant);
    return '${_two(date.hour)}:${_two(date.minute)}';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
  String get day => dateKey(taipei(scheduledAt));
  bool get pending =>
      !finished &&
      const {'pending', 'partial', 'mixed', 'requested'}.contains(result);
  String get resultLabel => switch (result) {
    'done' => '成功',
    'partial' => '部分完成',
    'mixed' => '待確認食用',
    'failed' => '未成功',
    'skipped' => '未執行',
    _ => '尚未記錄',
  };

  static bool canRecord(Map<String, dynamic> booking) {
    final medication = _map(booking['medication']);
    return booking['status'] == 'checked_in' &&
        booking['settlementConfirmed'] != true &&
        booking['settlementLocked'] != true &&
        booking['settledAt'] == null &&
        medication['state'] == 'confirmed' &&
        medication['finalized'] != true;
  }

  static List<BookingMedicationTask> fromBooking(
    Map<String, dynamic> booking, {
    bool includeRequested = false,
  }) {
    final medication = _map(booking['medication']);
    final state = medication['state'];
    final awaiting = state != 'confirmed';
    if (awaiting &&
        (!includeRequested ||
            !{'pending_shop', 'pending_customer'}.contains(state))) {
      return const [];
    }
    final reviewLabel = !awaiting
        ? ''
        : state == 'pending_customer'
        ? '待飼主確認'
        : '待店家核對';
    final request = _map(medication['request']);
    final names = <String, String>{
      // Older preference rows may carry a medicine name in `name`.
      // The booking pet snapshot is authoritative for pet identity.
      for (final pet in _list(request['preferences']))
        if ('${pet['name'] ?? ''}'.isNotEmpty)
          '${pet['petId']}': '${pet['name']}',
      for (final pet in _list(booking['pets']))
        if ('${pet['name'] ?? pet['petName'] ?? ''}'.trim().isNotEmpty)
          '${pet['petId'] ?? pet['id'] ?? ''}':
              '${pet['name'] ?? pet['petName'] ?? ''}',
    };
    const labels = {
      'oral': '口服藥',
      'topical': '擦藥',
      'spray': '噴藥',
      'eye': '點眼藥',
      'ear': '點耳藥',
      'supplement': '保健品',
    };
    final medicines = {
      for (final medicine in _list(request['medicines']))
        '${medicine['id']}': medicine,
    };
    final types = {
      for (final medicine in medicines.values)
        '${medicine['id']}': labels[medicine['type']] ?? '用藥',
    };
    final tasks = <BookingMedicationTask>[];
    final stored = _list(medication['tasks']).toList();
    if (awaiting && stored.isEmpty) {
      // Read-only customer preview. Never persist these rows as executable tasks.
      final slots =
          <String, ({String petId, DateTime time, Set<String> types})>{};
      final entries = _list(request['medicines']).toList();
      final preferences = entries.isNotEmpty
          ? entries
          : _list(request['preferences']);
      for (final entry in preferences) {
        final petId = '${entry['petId'] ?? ''}';
        if (petId.isEmpty) continue;
        final entryTypes = entry['types'] is List
            ? (entry['types'] as List).whereType<String>()
            : ['${entry['type'] ?? ''}'];
        for (final date in _list(entry['dates'])) {
          if (date['included'] == false || date['times'] is! List) continue;
          final day = '${date['date'] ?? ''}';
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) continue;
          for (final value in (date['times'] as List).whereType<String>()) {
            if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
              continue;
            }
            final time = DateTime.tryParse('${day}T$value:00+08:00');
            if (time == null || dateKey(taipei(time)) != day) continue;
            final key = 'requested:$petId:$day:$value';
            final slot = slots.putIfAbsent(
              key,
              () => (petId: petId, time: time, types: <String>{}),
            );
            slot.types.addAll(entryTypes.map((type) => labels[type] ?? '用藥'));
          }
        }
      }
      for (final slot in slots.entries) {
        final name = names[slot.value.petId]?.trim() ?? '';
        tasks.add(
          BookingMedicationTask(
            id: slot.key,
            petId: slot.value.petId,
            pet: name.isEmpty ? '寵物 ${slot.value.petId}' : name,
            scheduledAt: slot.value.time,
            result: 'requested',
            finished: false,
            types: slot.value.types.isEmpty ? '用藥' : slot.value.types.join('、'),
            reviewLabel: reviewLabel,
          ),
        );
      }
    }
    for (final raw in stored) {
      final id = '${raw['id'] ?? ''}';
      final time = DateTime.tryParse('${raw['scheduledAt'] ?? ''}');
      if (id.isEmpty || time == null) continue;
      final medicineIds = raw['medicineIds'] is List
          ? (raw['medicineIds'] as List).whereType<String>().toList()
          : const <String>[];
      final outcomes = _map(raw['medicineResults']);
      final snapshots = _map(raw['medicineDetailsSnapshot']);
      final details = <({String name, String result})>[];
      if (!awaiting && medicineIds.length > 1 && outcomes.isNotEmpty) {
        for (final id in medicineIds) {
          final type = types[id] ?? '用藥';
          final name =
              '${_map(snapshots[id])['name'] ?? medicines[id]?['name'] ?? ''}'
                  .trim();
          details.add((
            name: name.isEmpty || name == type ? type : '$type · $name',
            result: '${outcomes[id] ?? ''}',
          ));
        }
      }
      final taskTypes = medicineIds
          .map((id) => types[id])
          .whereType<String>()
          .toSet()
          .join('、');
      final name = names[raw['petId']]?.trim() ?? '';
      tasks.add(
        BookingMedicationTask(
          id: id,
          petId: '${raw['petId'] ?? ''}',
          pet: name.isEmpty ? '寵物 ${raw['petId'] ?? ''}' : name,
          scheduledAt: time,
          result: awaiting ? 'requested' : '${raw['result'] ?? 'pending'}',
          finished: !awaiting && raw['finished'] == true,
          medicineOutcomes: details,
          earlyCheckout: raw['earlyCheckout'] == true,
          types: taskTypes.isEmpty ? '用藥' : taskTypes,
          actualAt: awaiting
              ? null
              : DateTime.tryParse('${raw['actualAt'] ?? ''}'),
          reviewLabel: reviewLabel,
        ),
      );
    }
    return tasks..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }
}
