import 'dart:async';
import 'package:flutter/material.dart';

/// Rebuilds the open form at its opening boundary and when returning to the app.
class CareOpeningClock extends ChangeNotifier with WidgetsBindingObserver {
  CareOpeningClock({required this.opensAt, DateTime Function()? now})
    : now = now ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
    _arm();
  }
  final DateTime opensAt;
  final DateTime Function() now;
  Timer? _timer;
  bool get isOpen => !now().isBefore(opensAt);
  void _arm() {
    _timer?.cancel();
    final remaining = opensAt.difference(now());
    if (remaining > Duration.zero) {
      _timer = Timer(remaining, () {
        notifyListeners();
        _arm();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      notifyListeners();
      _arm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class CareOpeningNotice extends StatelessWidget {
  const CareOpeningNotice({
    super.key,
    required this.opensAt,
    required this.locked,
  });
  final DateTime opensAt;
  final bool locked;
  static String taipeiLabel(DateTime instant) {
    final t = instant.toUtc().add(const Duration(hours: 8));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.month)}/${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      key: ValueKey(locked ? 'care-opening-locked' : 'care-opening-ready'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFFFF2D9) : const Color(0xFFEAF6EC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: locked ? const Color(0xFFE3B65B) : const Color(0xFF9FC7A7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            locked ? Icons.schedule_outlined : Icons.check_circle_outline,
            color: locked ? const Color(0xFF935F13) : const Color(0xFF28663C),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locked ? '尚未開放填寫' : '已開放填寫',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (locked) ...[
                  Text(
                    '${taipeiLabel(opensAt)} 開放（台灣時間）',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Text(
                    '目前可查看安排、預寫備註；到時間會自動啟用結果與儲存，不用重新進入。',
                    style: TextStyle(fontSize: 12),
                  ),
                  const Text(
                    '這是系統填寫時窗，實際執行請依原訂安排。',
                    style: TextStyle(fontSize: 12),
                  ),
                ] else
                  const Text('請依實際執行情況填寫結果。', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
