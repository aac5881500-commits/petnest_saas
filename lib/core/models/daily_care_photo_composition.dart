import 'dart:convert';
import 'daily_care_photo_model.dart';

/// Per-report display choices. Original uploads and downloads remain unchanged.
class DailyCarePhotoComposition {
  static const key = '_photoComposition';
  const DailyCarePhotoComposition([
    this.slots = const [],
    this.hidden = const [],
  ]);
  final List<Map<String, dynamic>> slots;
  final List<String> hidden;
  factory DailyCarePhotoComposition.decode(Object? raw) {
    try {
      final data = raw is String ? jsonDecode(raw) : raw;
      if (data is! Map) return const DailyCarePhotoComposition();
      final slots = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (final slot in (data['slots'] is List ? data['slots'] : const [])) {
        if (slot is! Map || slot['id'] is! String || !seen.add(slot['id'])) {
          continue;
        }
        double number(String k, double fallback, double min, double max) {
          final n = slot[k];
          return n is num && n.isFinite
              ? n.toDouble().clamp(min, max)
              : fallback;
        }

        slots.add({
          'id': slot['id'],
          'x': number('x', 0, -1, 1),
          'y': number('y', 0, -1, 1),
          'zoom': number('zoom', 1, .25, 3),
        });
        if (slots.length == 3) break;
      }
      return DailyCarePhotoComposition(
        slots,
        (data['hidden'] is List ? data['hidden'] as List : const [])
            .whereType<String>()
            .take(3)
            .toList(),
      );
    } catch (_) {
      return const DailyCarePhotoComposition();
    }
  }
  String encode() => jsonEncode({'slots': slots, 'hidden': hidden});
  Map<String, dynamic> crop(String id) => slots.firstWhere(
    (slot) => slot['id'] == id,
    orElse: () => {'id': id, 'x': 0.0, 'y': 0.0, 'zoom': 1.0},
  );
  List<DailyCarePhotoModel> arrange(List<DailyCarePhotoModel> photos) {
    final available = {
      for (final p in photos)
        if (!p.retentionEnded && !hidden.contains(p.id)) p.id: p,
    };
    return [
      for (final s in slots)
        if (available.containsKey(s['id'])) available.remove(s['id'])!,
      ...available.values,
    ];
  }

  DailyCarePhotoComposition remap(Map<String, String> ids) =>
      DailyCarePhotoComposition(
        [
          for (final s in slots) {...s, 'id': ids[s['id']] ?? s['id']},
        ],
        [for (final id in hidden) ids[id] ?? id],
      );
}
