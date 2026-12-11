part of 'medication_widgets.dart';

List<String> _medicationRequestTypes(Map<String, dynamic> entry) {
  final requested = entry['types'];
  final types = [
    if (requested is List) ...requested.whereType<String>(),
    if (entry['type'] case final String type) type,
  ];
  return types.map((type) => medicationTypes[type]).nonNulls.toSet().toList();
}

List<String> _medicationRequestTimes(Map<String, dynamic> entry) {
  final requested = entry['times'];
  return requested is List
      ? requested
            .whereType<String>()
            .where((time) => time.trim().isNotEmpty)
            .toList()
      : const [];
}

String _shortMedicationDate(Object? value) {
  final date = DateTime.tryParse('$value');
  return date == null ? '$value' : '${date.month}/${date.day}';
}

List<String> _medicationScheduleLines(Map<String, dynamic> entry) => [
  for (final day in _datedMedicationTimes(entry))
    "${_shortMedicationDate(day['date'])} ${_medTimes(day).join('、')}",
  if (_medicationRequestTimes(entry) case final times when times.isNotEmpty)
    '每日 ${times.join('、')}',
];

List<String> _medicationHandoverDetails(Map<String, dynamic> entry) => [
  if (entry['name'] case final String name when name.isNotEmpty) '藥名 $name',
  if (entry['dose'] case final String dose when dose.isNotEmpty) '每次 $dose',
  if (entry['note'] case final String note when note.isNotEmpty) '注意事項 $note',
];

String _medicationRequestLine(Map<String, dynamic> entry, String petName) {
  final labels = _medicationRequestTypes(entry);
  return [
    petName.isEmpty ? '貓咪' : petName,
    if (labels.isNotEmpty) labels.join('、'),
    ..._medicationScheduleLines(entry),
    ..._medicationHandoverDetails(entry),
  ].join('・');
}

class _CustomerMedicationRequest extends StatelessWidget {
  const _CustomerMedicationRequest({
    required this.entry,
    required this.petName,
  });

  final Map<String, dynamic> entry;
  final String petName;

  @override
  Widget build(BuildContext context) {
    final theme = BookingDetailUi.of(context);
    final types = _medicationRequestTypes(entry);
    final days = _medicationScheduleLines(entry);
    final times = _medicationRequestTimes(entry);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.pets_outlined, size: 18, color: theme.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    petName.isEmpty ? '貓咪' : petName,
                    style: TextStyle(
                      color: theme.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (types.isNotEmpty)
                    Text(types.join('、'), style: TextStyle(color: theme.muted)),
                  for (final detail in _medicationHandoverDetails(entry))
                    Text(detail, style: TextStyle(color: theme.muted)),
                  if (times.isEmpty)
                    for (final day in days)
                      Text(day, style: TextStyle(color: theme.text)),
                  if (times.isNotEmpty) ...[
                    Text(
                      '每日希望時段',
                      style: TextStyle(color: theme.muted, fontSize: 12),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final time in times)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.card,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              child: Text(
                                time,
                                style: TextStyle(
                                  color: theme.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Map<String, dynamic> _recordedMedicine(
  Map<String, dynamic> task,
  Map<String, dynamic> medicine,
) => {
  ...medicine,
  ...medMap(medMap(task['medicineDetailsSnapshot'])[medicine['id']]),
};

String _medicineTitle(Map<String, dynamic> medicine) {
  final name = '${medicine['name'] ?? ''}'.trim();
  final dose = '${medicine['dose'] ?? ''}'.trim();
  return [
    name.isEmpty ? (medicationTypes[medicine['type']] ?? '用藥') : name,
    if (dose.isNotEmpty) dose,
  ].join(' · ');
}
