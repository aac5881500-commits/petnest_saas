part of 'room_dashboard_page.dart';

extension _RoomDashboardPageFeedback on _RoomDashboardPageState {
  Widget _errorPane(String title, Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _updateSplitState(() => _streamRetry += 1),
              child: const Text('重新載入畫面'),
            ),
          ],
        ),
      ),
    );
  }
}
