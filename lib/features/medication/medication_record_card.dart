import 'package:flutter/material.dart';
import '../../core/models/booking_medication_task.dart';

/// Read-only execution receipt. Original schedule and confirmation stay distinct.
class MedicationRecordCard extends StatelessWidget {
  const MedicationRecordCard({
    super.key,
    required this.entry,
    required this.room,
    required this.owner,
    required this.scheduled,
    required this.actual,
    required this.note,
    required this.medicines,
    this.action,
  });
  final BookingMedicationTask entry;
  final String room, owner, scheduled, actual, note;
  final List<Widget> medicines;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final early = entry.earlyCheckout;
    final color = early
        ? const Color(0xFF94603C)
        : switch (entry.result) {
            'done' => const Color(0xFF397451),
            'failed' => const Color(0xFFB34A43),
            _ => const Color(0xFF687187),
          };
    Widget time(String label, String value, IconData icon) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F5EF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF81796D)),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDFA),
        border: Border.all(color: const Color(0xFFE9DFD1)),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .10),
                child: Icon(Icons.pets, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.pet,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '房間 $room${owner.isEmpty ? '' : ' · 飼主 $owner'}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF81796D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  early
                      ? Icons.event_busy_outlined
                      : entry.result == 'done'
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 20,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    early
                        ? '提早退房・後續未執行'
                        : '${entry.types} · ${entry.resultLabel}',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, bounds) {
              final planned = time('原定用藥時間', scheduled, Icons.schedule);
              final recorded = time(
                early ? '未執行確認時間' : '實際執行時間',
                actual.isEmpty ? '尚未登錄' : actual,
                Icons.task_alt,
              );
              return bounds.maxWidth < 420
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [planned, const SizedBox(height: 8), recorded],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: planned),
                        const SizedBox(width: 12),
                        Expanded(child: recorded),
                      ],
                    );
            },
          ),
          if (medicines.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              '藥品與使用說明',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            ...medicines,
          ],
          if (note.trim().isNotEmpty) ...[
            const Divider(height: 24),
            const Text(
              '結果備註',
              style: TextStyle(fontSize: 12, color: Color(0xFF81796D)),
            ),
            const SizedBox(height: 6),
            Text(note),
          ],
          if (entry.pending) ...[
            const SizedBox(height: 12),
            const Text('請依實際照護情況登錄結果。', style: TextStyle(fontSize: 12)),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
