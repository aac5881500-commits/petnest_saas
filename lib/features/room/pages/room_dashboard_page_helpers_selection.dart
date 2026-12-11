part of 'room_dashboard_page.dart';

extension _RoomDashboardPageSelection on _RoomDashboardPageState {
  String _displayRoomId(List<_DashRoom> filtered) {
    if (_selectedRoomId.isNotEmpty &&
        filtered.any((_DashRoom row) => row.id == _selectedRoomId)) {
      return _selectedRoomId;
    }
    for (final _DashRoom row in filtered) {
      if (row.label == '入住中') {
        return row.id;
      }
    }
    if (filtered.isNotEmpty) {
      return filtered.first.id;
    }
    return '';
  }

  void _syncDesktopRoomSelection(String displayRoomId) {
    if (displayRoomId == _selectedRoomId) {
      return;
    }
    final String previous = _selectedRoomId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedRoomId != previous) {
        return;
      }
      _updateSplitState(() {
        _selectedRoomId = displayRoomId;
      });
    });
  }

  _DashRoom? _roomById(List<_DashRoom> rows, String id) {
    if (id.isEmpty) {
      return null;
    }
    for (final _DashRoom row in rows) {
      if (row.id == id) {
        return row;
      }
    }
    return null;
  }
}
