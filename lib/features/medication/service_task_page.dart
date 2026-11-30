import 'dart:typed_data';
import 'care_task_photo_field.dart';
import 'care_opening_notice.dart';
import 'dart:async';
import 'booking_time_test_banner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import '../../core/models/booking_service_task.dart';
import 'care_actual_time_field.dart';
import '../../core/models/booking_medication_task.dart';
import '../../core/services/booking_service.dart';
import '../../core/services/shop_task_center_service.dart';

class ServiceTaskPage extends StatefulWidget {
  const ServiceTaskPage({
    super.key,
    required this.shopId,
    required this.bookingId,
    required this.taskId,
    required this.scheduledAt,
    this.canManage = true,
    this.onRecorded,
  });
  final String shopId, bookingId, taskId, scheduledAt;
  final bool canManage;
  final VoidCallback? onRecorded;
  @override
  State<ServiceTaskPage> createState() => _ServiceTaskPageState();
}

class _ServiceTaskPageState extends State<ServiceTaskPage> {
  late final _access = ShopTaskCenterService.instance.loadAccess(widget.shopId);
  late final _booking = BookingService.instance.streamBooking(widget.bookingId);
  final _note = TextEditingController();
  String? _result;
  Uint8List? _photoBytes;
  bool _resultSaved = false;
  int? _expectedRevision;
  bool _loadedRecord = false;
  late final DateTime _scheduled = DateTime.parse(widget.scheduledAt);
  late DateTime _actual = initialCareActualTime(_scheduled, DateTime.now());
  bool _saving = false;
  String? _error;
  Map<String, dynamic> _latestBooking = const {};
  DateTime get _opensAt => _scheduled.subtract(const Duration(hours: 1));

  bool get _tooEarly =>
      _opensAt.isAfter(DateTime.now()) &&
      activeBookingTimeTest(_latestBooking, widget.bookingId) == null;

  late final CareOpeningClock _openingClock;
  void _refreshOpening() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _openingClock = CareOpeningClock(opensAt: _opensAt)
      ..addListener(_refreshOpening);
  }

  @override
  void dispose() {
    _openingClock.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(DateTime? checkIn) async {
    if (_saving || _tooEarly) return;
    if (_result == null) {
      setState(() => _error = '請選擇執行結果。');
      return;
    }
    final timeError = serviceActualTimeError(
      actual: _result == 'skipped' ? DateTime.now() : _actual,
      checkIn: checkIn,
      now: DateTime.now(),
      skipped: _result == 'skipped',
      timeTest: activeBookingTimeTest(_latestBooking, widget.bookingId) != null,
    );
    if (timeError != null) {
      setState(() => _error = timeError);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (!_resultSaved) {
        await FirebaseFunctions.instanceFor(
          region: 'asia-east1',
        ).httpsCallable('recordBookingServiceTask').call({
          'bookingId': widget.bookingId,
          'taskId': widget.taskId,
          'scheduledAt': widget.scheduledAt,
          'result': _result,
          if (_expectedRevision != null) 'expectedRevision': _expectedRevision,
          'note': _note.text.trim(),
          'actualAt': (_result == 'skipped' ? DateTime.now() : _actual)
              .toUtc()
              .toIso8601String(),
        });
        _resultSaved = true;
      }
      if (_photoBytes case final bytes?) {
        await uploadCareTaskPhoto(
          bookingId: widget.bookingId,
          taskId: widget.taskId,
          kind: 'service',
          bytes: bytes,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('結果已儲存，客戶訂單已同步更新')));
      setState(() => _saving = false);
      final onRecorded = widget.onRecorded;
      if (onRecorded != null) {
        onRecorded();
      } else {
        Navigator.pop(context);
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        setState(
          () => _error = _resultSaved
              ? '結果已儲存，照片上傳失敗，可再試一次。'
              : serviceResultErrorMessage(e),
        );
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _error = _resultSaved ? '結果已儲存，照片上傳失敗，可再試一次。' : '無法儲存，請檢查連線後再試',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: widget.onRecorded == null
          ? AppBar(title: const Text('填寫服務結果'))
          : null,
      body: FutureBuilder<ShopTaskAccess>(
        future: _access,
        builder: (context, access) {
          if (access.hasError) return const Center(child: Text('無法驗證權限，請返回重試'));
          if (!access.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!access.data!.canViewBookings) {
            return const Center(child: Text('你沒有照護執行權限'));
          }
          return StreamBuilder<Map<String, dynamic>?>(
            stream: _booking,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('無法讀取訂單，請返回重試'));
              }
              if (!snapshot.hasData) {
                return const Center(child: Text('正在讀取或訂單已不存在'));
              }
              final b = snapshot.data!;
              _latestBooking = b;
              if (b['shopId'] != widget.shopId) {
                return const Center(child: Text('找不到這筆服務'));
              }
              final task = BookingServiceTask.fromBooking(b)
                  .where(
                    (t) =>
                        t.id == widget.taskId &&
                        t.scheduledAt.isAtSameMomentAs(
                          DateTime.tryParse(widget.scheduledAt) ??
                              DateTime.utc(1970),
                        ),
                  )
                  .firstOrNull;
              if (task == null) {
                return const Center(child: Text('時程已變更，請回待辦重新開啟'));
              }
              if (!_loadedRecord) {
                _loadedRecord = true;
                if (task.record.isNotEmpty) {
                  _expectedRevision =
                      (task.record['revision'] as num?)?.toInt() ?? 0;
                  _result = task.result;
                  _actual = task.actualAt ?? _actual;
                  _note.text = '${task.record['note'] ?? ''}';
                }
              }
              final checkIn = serviceBookingStart(b);
              final today = BookingMedicationTask.dateKey(
                BookingMedicationTask.taipei(DateTime.now()),
              );
              final writable =
                  widget.canManage &&
                  BookingServiceTask.canRecord(b) &&
                  task.petId.isNotEmpty;
              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 640,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      BookingTimeTestBanner(
                        booking: b,
                        bookingId: widget.bookingId,
                      ),
                      _ServiceSection(
                        icon: Icons.pets_outlined,
                        title: task.title,
                        highlighted: true,
                        children: [
                          Text(
                            '${task.pet} · ${(b['roomName'] ?? '').toString().trim().isEmpty ? '尚未分房' : b['roomName']}',
                          ),
                          Text('預約時段　${task.day}　${task.slot}'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (writable)
                        CareOpeningNotice(opensAt: _opensAt, locked: _tooEarly),
                      if (!writable) ...[
                        Text(
                          task.petId.isEmpty
                              ? '寵物資料待核對，請先與家長確認'
                              : task.pending
                              ? (b['status'] == 'confirmed'
                                    ? '辦理入住後即可登記服務結果。'
                                    : '訂單目前不可填寫')
                              : task.resultLabel,
                        ),
                        if (task.actualAt case final time?)
                          Text('實際 ${_taipeiDateTimeLabel(time)}'),
                        Text('${task.record['note'] ?? ''}'),
                      ] else ...[
                        _ServiceSection(
                          icon: Icons.fact_check_outlined,
                          title: '本次執行結果',
                          children: [
                            Row(
                              children: [
                                for (final (value, label, icon, color)
                                    in const [
                                      (
                                        'done',
                                        '已完成',
                                        Icons.check_circle_outline,
                                        Color(0xFF237546),
                                      ),
                                      (
                                        'partial',
                                        '部分完成',
                                        Icons.pending_outlined,
                                        Color(0xFF67469A),
                                      ),
                                      (
                                        'skipped',
                                        '未執行',
                                        Icons.pause_circle_outline,
                                        Color(0xFF626879),
                                      ),
                                    ])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 76),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 8,
                                          ),
                                          foregroundColor: _result == value
                                              ? Colors.white
                                              : color,
                                          backgroundColor: _result == value
                                              ? color
                                              : color.withValues(alpha: .06),
                                          side: BorderSide(
                                            color: color.withValues(alpha: .3),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed:
                                            _saving || _tooEarly || _resultSaved
                                            ? null
                                            : () => setState(
                                                () => _result = value,
                                              ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(icon, size: 22),
                                            const SizedBox(height: 4),
                                            Text(
                                              label,
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ServiceSection(
                          icon: Icons.schedule,
                          title: '執行時間',
                          children: [
                            if (_result == 'skipped')
                              const Text('未執行只記錄本次確認時間，原訂時段保留；費用另以加收／減免核對。')
                            else
                              CareActualTimeField(
                                scheduledAt: _scheduled,
                                value: _actual,
                                enabled: !_saving && !_tooEarly,
                                onChanged: (value) => setState(() {
                                  _actual = value;
                                  _error = null;
                                }),
                              ),
                            if (_result != 'skipped' && checkIn != null)
                              Text('入住起算時間 ${_taipeiDateTimeLabel(checkIn)}'),
                            if (_result != 'skipped' && task.day == today)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: _saving || _tooEarly
                                      ? null
                                      : () => setState(() {
                                          _actual = initialCareActualTime(
                                            _scheduled,
                                            DateTime.now(),
                                          );
                                          _error = null;
                                        }),
                                  child: const Text('使用現在時間'),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ServiceSection(
                          icon: Icons.notes_outlined,
                          title: '服務備註',
                          children: [
                            TextField(
                              controller: _note,
                              enabled: !_saving,
                              minLines: 3,
                              maxLines: 5,
                              maxLength: 1000,
                              decoration: InputDecoration(
                                labelText: _result == 'done'
                                    ? '給家長的說明（選填）'
                                    : '原因與後續安排（選填）',
                                hintText: '可記錄服務情況與後續安排。',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ServiceSection(
                          icon: Icons.info_outline,
                          title: '送出前確認',
                          children: [
                            const Text(
                              '送出後會通知客戶並同步到訂單。若有照護回報，也會帶入同日回報。送出前請確認寵物與時段，填寫錯誤可重新開啟修正。',
                            ),
                            if (_result == 'partial' || _result == 'skipped')
                              const Text(
                                '部分完成或未執行不會自動改價或退款，請另外確認費用與後續安排。',
                                style: TextStyle(color: Color(0xFF8A4C16)),
                              ),
                          ],
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        CareTaskPhotoField(
                          bytes: _photoBytes,
                          enabled: !_saving && !_tooEarly,
                          hasPhoto:
                              (_latestBooking['careTaskPhotos']
                                  as Map?)?['service:${widget.taskId}'] !=
                              null,
                          onChanged: (bytes) =>
                              setState(() => _photoBytes = bytes),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _saving || _tooEarly || _result == null
                              ? null
                              : () => _save(checkIn),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.check),
                          label: Text(
                            _saving
                                ? '正在儲存…'
                                : _resultSaved
                                ? '完成照片上傳'
                                : '確認結果並同步給客戶',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}

class _ServiceSection extends StatelessWidget {
  const _ServiceSection({
    required this.icon,
    required this.title,
    required this.children,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: highlighted
          ? colors.primaryContainer.withValues(alpha: 0.45)
          : colors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                Icon(icon, color: colors.primary, size: 20),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

String _taipeiDateTimeLabel(DateTime value) =>
    '${BookingMedicationTask.dateKey(BookingMedicationTask.taipei(value))} '
    '${BookingMedicationTask.timeLabel(value)}';

DateTime? serviceBookingStart(Map<String, dynamic> booking) {
  for (final key in const [
    'actualStartAt',
    'checkInAt',
    'checkedInAt',
    'scheduledStartAt',
    'startAt',
    'startDate',
  ]) {
    final value = booking[key];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num && value.isFinite) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      final isDateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
      final date = DateTime.tryParse(
        isDateOnly ? '${value}T00:00:00+08:00' : value,
      );
      if (date != null) return date;
    }
  }
  return null;
}

String? serviceActualTimeError({
  required DateTime actual,
  required DateTime? checkIn,
  required DateTime now,
  bool skipped = false,
  bool timeTest = false,
}) {
  if (!skipped && checkIn == null) return '缺少有效的入住時間，請先核對訂單資料。';
  if (!skipped &&
      checkIn != null &&
      actual.millisecondsSinceEpoch ~/ 60000 <
          checkIn.millisecondsSinceEpoch ~/ 60000) {
    return '實際時間早於入住時間 ${_taipeiDateTimeLabel(checkIn)}，請修改時間。';
  }
  if (!timeTest && actual.isAfter(now.add(const Duration(minutes: 1)))) {
    return '實際時間晚於現在，請修改時間。';
  }
  return null;
}

String serviceResultErrorMessage(FirebaseFunctionsException error) {
  if (const {
    'internal',
    'unavailable',
    'deadline-exceeded',
  }.contains(error.code)) {
    return '暫時無法確認儲存結果。請返回訂單查看是否已有紀錄，再重試；若持續發生，請聯繫管理員。';
  }
  if (error.code == 'unauthenticated') return '登入已逾時，請重新登入後再填寫。';
  return error.message ?? '無法儲存結果，請返回訂單重新開啟。';
}
