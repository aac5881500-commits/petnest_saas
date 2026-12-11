part of 'room_dashboard_page.dart';

extension _RoomDashboardPageActions on _RoomDashboardPageState {
  Future<void> _polishedRoomAction({
    required OperationsRoom room,
    required String status,
    required List<QueryDocumentSnapshot> bookings,
    required List<Map<String, dynamic>> occupancies,
    required Map<String, String> calendarStatus,
    required DailyCareReportCenterSnapshot? report,
  }) async {
    if (_busyKeys.isNotEmpty) return;
    final date = selectedDate;
    final row = _buildRow(
      room: room.data,
      bookings: bookings,
      occupancies: occupancies,
      calendarStatus: calendarStatus,
      report: report,
    );
    if (DateUtils.dateOnly(
      date,
    ).isBefore(DailyCareDateHelper.todayInTaipei())) {
      return;
    }
    if (status == 'cleaning_complete' && row.presentation.value == 'cleaning') {
      await _completeCleaning(row);
      return;
    }
    if (!['closed', 'maintenance'].contains(status) ||
        row.dayBookings.isNotEmpty ||
        row.presentation.value != 'available') {
      return;
    }
    final label = status == 'closed' ? '關閉此日' : '設為維修中';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label？'),
        content: Text(
          '${room.name}・${DateFormat('yyyy/MM/dd').format(date)}\n此操作會影響該房間當日的前台預訂。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('確認'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runRoomAction(
      roomId: room.id,
      successMessage: '${room.name} 已$label',
      action: () => ShopService.instance.setRoomStatus(
        shopId: widget.shopId,
        roomId: room.id,
        roomName: room.name,
        date: opsDateKey(date),
        status: status,
      ),
    );
  }

  Widget _rowActions({
    required _DashRoom row,
    required bool busy,
    required bool reportsOn,
    required bool splitSelect,
  }) {
    Widget button({required String label, required VoidCallback? onPressed}) {
      return TextButton(
        onPressed: busy ? null : onPressed,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        child: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      );
    }

    final List<Widget> actions = <Widget>[];
    if (row.label == DaycareOccupancyService.cleaningLabel) {
      actions.add(
        button(label: '完成清潔', onPressed: () => _completeCleaning(row)),
      );
    }
    if (row.label == DaycareOccupancyService.disabledLabel) {
      actions.add(
        button(
          label: '啟用房間',
          onPressed: () => _runRoomAction(
            roomId: row.id,
            successMessage: '${row.name} 已啟用',
            action: () => ShopService.instance.updateRoomStatus(
              shopId: widget.shopId,
              roomId: row.id,
              enabled: true,
            ),
          ),
        ),
      );
    }
    if (reportsOn && row.label == '入住中' && row.pendingSessions > 0) {
      actions.add(
        button(
          label: '回報',
          onPressed: row.bookingId.isEmpty
              ? null
              : () {
                  if (splitSelect &&
                      MediaQuery.sizeOf(context).width >=
                          _RoomDashboardPageState._splitMin) {
                    _updateSplitState(() {
                      _selectedRoomId = row.id;
                    });
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DailyCareReportCenterPage(
                        shopId: widget.shopId,
                        canOperate: true,
                        initialBookingId: row.bookingId,
                        focusBookingId: row.bookingId,
                      ),
                    ),
                  );
                },
        ),
      );
    }
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }
    if (actions.length == 1) {
      return actions.single;
    }
    return Wrap(spacing: 0, children: actions);
  }

  Future<void> _runRoomAction({
    required String roomId,
    required String successMessage,
    required Future<void> Function() action,
  }) async {
    final String key = _actionKey(roomId);
    if (_busyKeys.contains(key)) {
      return;
    }
    _updateSplitState(() {
      _busyKeys.add(key);
    });
    try {
      await action();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('操作失敗：$error'),
        ),
      );
    } finally {
      if (mounted) {
        _updateSplitState(() {
          _busyKeys.remove(key);
        });
      }
    }
  }

  List<RoomDayBookingChoice> _bookingChoices(
    List<QueryDocumentSnapshot> bookings,
  ) {
    final List<RoomDayBookingChoice> choices = <RoomDayBookingChoice>[];
    for (final QueryDocumentSnapshot doc in bookings) {
      final Object? raw = doc.data();
      if (raw is! Map) {
        continue;
      }
      choices.add(
        RoomDayBookingChoice(id: doc.id, data: Map<String, dynamic>.from(raw)),
      );
    }
    return choices;
  }

  void _onRoomCardTap(_DashRoom row, {required bool openRecord}) {
    if (!openRecord) {
      _onRoomSurfaceTap(row);
      return;
    }
    _openCalendar(row.room);
  }

  void _onRoomSurfaceTap(_DashRoom row) {
    final RoomOverviewGestureResult result = resolveRoomOverviewGesture(
      gesture: RoomOverviewGesture.roomCard,
      roomId: row.id,
      date: selectedDate,
    );
    if (result.navigatesToOrder) {
      return;
    }
    _updateSplitState(() {
      _selectedRoomId = result.roomId ?? row.id;
    });
  }

  void _onWeekDotTap({required _DashRoom row, required int index}) {
    if (index < 0 || index >= weekDays.length) {
      return;
    }
    final RoomOverviewGestureResult result = resolveRoomOverviewGesture(
      gesture: RoomOverviewGesture.weekDot,
      roomId: row.id,
      date: weekDays[index],
    );
    if (result.navigatesToOrder || result.date == null) {
      return;
    }
    _updateSplitState(() {
      selectedDate = result.date!;
      _selectedRoomId = result.roomId ?? row.id;
    });
  }

  Future<void> _completeCleaning(_DashRoom row) async {
    final String? result = await showRoomCleaningCompleteDialog(context);
    if (result == null || !mounted) {
      return;
    }
    await _runRoomAction(
      roomId: row.id,
      successMessage: result == 'available'
          ? '${row.name} 清潔完成，房間已恢復開放'
          : '${row.name} 清潔完成，今日繼續維持關閉',
      action: () => ShopService.instance.setRoomStatus(
        shopId: widget.shopId,
        roomId: row.id,
        roomName: row.name,
        date: dateStr,
        status: result,
        cleaningCompleted: true,
        reopened: result == 'available',
      ),
    );
  }

  Future<void> _openCalendar(Map<String, dynamic> room) async {
    String roomTypeName = (room['roomTypeName'] ?? '未設定房型').toString();
    String roomImageUrl = '';
    final String roomTypeId = (room['roomTypeId'] ?? '').toString();
    if (roomTypeId.isNotEmpty) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> roomTypeDoc =
            await FirebaseFirestore.instance
                .collection('shops')
                .doc(widget.shopId)
                .collection('room_types')
                .doc(roomTypeId)
                .get();
        final Map<String, dynamic>? roomTypeData = roomTypeDoc.data();
        if (roomTypeData != null) {
          roomTypeName = (roomTypeData['name'] ?? roomTypeName).toString();
          roomImageUrl = _roomTypeImageUrl(roomTypeData);
        }
      } catch (_) {}
    }
    if (!mounted) {
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomCalendarPage(
          shopId: widget.shopId,
          roomId: room['id'],
          roomName: room['name'] ?? '',
          roomTypeName: roomTypeName,
          roomImageUrl: roomImageUrl,
          focusDate: selectedDate,
        ),
      ),
    );
  }
}
