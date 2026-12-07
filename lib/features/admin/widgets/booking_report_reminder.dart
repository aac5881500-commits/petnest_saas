import '../../../core/models/booking_kind.dart';
import 'package:flutter/material.dart';
import '../../../core/models/daily_care_date_helper.dart';
import '../../../core/models/daily_care_record_model.dart';
import '../../../core/models/daily_care_report_center_snapshot.dart';
import '../../../core/models/daily_care_setting_model.dart';
import '../../../core/services/daily_care_record_service.dart';
import '../../../core/services/daily_care_report_center_service.dart';
import '../../../core/services/daily_care_setting_service.dart';
import '../../medication/care_task_dialog.dart';

/// An order-scoped report reminder independent of timed care tasks.
class BookingReportReminder extends StatefulWidget {
  const BookingReportReminder({
    super.key,
    required this.shopId,
    required this.bookingId,
    required this.booking,
    required this.canOperate,
    this.snapshotStream,
    this.onOpen,
  });
  final String shopId, bookingId;
  final Map<String, dynamic> booking;
  final bool canOperate;
  final Stream<DailyCareReportCenterSnapshot>? snapshotStream;
  final VoidCallback? onOpen;
  @override
  State<BookingReportReminder> createState() => _BookingReportReminderState();
}

class _BookingReportReminderState extends State<BookingReportReminder> {
  late final _settings = widget.snapshotStream == null
      ? DailyCareSettingService.instance.streamSetting(widget.shopId)
      : null;
  Stream<List<DailyCareRecordModel>>? _records;
  String _signature = '';
  Map<String, dynamic> get booking => {
    ...widget.booking,
    'bookingId': widget.bookingId,
  };
  DailyCareReportCenterSnapshot snapshot(
    DailyCareSettingModel setting,
    List<DailyCareRecordModel> records,
  ) => DailyCareReportCenterService.buildTodaySnapshot(
    shopId: widget.shopId,
    setting: setting,
    checkedIn: [booking],
    canOperate: widget.canOperate,
    today: DailyCareDateHelper.todayInTaipei(),
    records: records,
  );
  void open() {
    if (widget.onOpen != null) {
      widget.onOpen!();
      return;
    }
    openOrderCareReport(
      context,
      shopId: widget.shopId,
      bookingId: widget.bookingId,
      canManage: widget.canOperate,
    );
  }

  Widget card(DailyCareReportCenterSnapshot? data, {bool error = false}) {
    if (!error && (data == null || data.totalCount == 0)) {
      return const SizedBox.shrink();
    }
    final today = DailyCareDateHelper.todayInTaipei();
    final items =
        data?.items
            .where((e) => DailyCareDateHelper.dateOnly(e.recordDate) == today)
            .toList() ??
        [];
    final done = items.where((e) => e.isCompleted).length;
    final pending = items.where((e) => e.isPendingFill).length;
    final total = data?.totalCount ?? 0;
    final message = error
        ? '回報狀態載入失敗，請開啟確認'
        : data == null
        ? '正在讀取回報狀態…'
        : items.isNotEmpty
        ? '今日 $done / ${items.length} 場已完成${pending > 0 ? '・待回報 $pending 場' : ''}'
        : total > 0
        ? '本筆 ${data.completedCount} / $total 場已完成・今日無應回報場次'
        : '目前沒有應回報場次';
    return Container(
      key: const ValueKey('booking-report-reminder'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8C899)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_outlined, size: 16),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  '每日照護回報',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: pending > 0 ? const Color(0xFFB65D13) : null,
            ),
          ),
          if (data != null && total > 0 && items.isNotEmpty)
            Text(
              '整筆訂單 ${data.completedCount} / $total 場已完成',
              style: const TextStyle(fontSize: 12),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: open,
              icon: const Icon(Icons.edit_note, size: 16),
              label: Text(pending > 0 ? '填寫本筆回報' : '查看本筆回報'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.snapshotStream != null) {
      return StreamBuilder<DailyCareReportCenterSnapshot>(
        stream: widget.snapshotStream,
        builder: (_, s) =>
            card(s.data, error: s.hasError || s.data?.hasError == true),
      );
    }
    return StreamBuilder<DailyCareSettingModel>(
      stream: _settings,
      builder: (_, s) {
        if (s.hasError) return card(null, error: true);
        if (!s.hasData) return card(null);
        final enabled = BookingKind.isDaycare(booking)
            ? s.data!.daycareEnabled
            : s.data!.enabled;
        if (!enabled) return const SizedBox.shrink();
        final empty = snapshot(s.data!, []);
        if (empty.items.isEmpty) return const SizedBox.shrink();
        final signature = empty.items.map((e) => e.id).join('|');
        if (_records == null || _signature != signature) {
          _signature = signature;
          _records = DailyCareRecordService.instance.streamBookingRecords(
            shopId: widget.shopId,
            bookingId: widget.bookingId,
            careDates: empty.items.map((e) => e.recordDate).toSet().toList(),
            sessionCount: empty.items.isEmpty
                ? 3
                : empty.items
                      .map((e) => e.sessionIndex + 1)
                      .reduce((a, b) => a > b ? a : b),
          );
        }
        return StreamBuilder<List<DailyCareRecordModel>>(
          stream: _records,
          builder: (_, r) => card(
            r.hasData ? snapshot(s.data!, r.data!) : null,
            error: r.hasError,
          ),
        );
      },
    );
  }
}

class BookingCareReminderColumns extends StatelessWidget {
  const BookingCareReminderColumns({
    super.key,
    required this.report,
    this.timed,
  });
  final Widget report;
  final Widget? timed;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      if (timed == null) return report;
      if (c.maxWidth < 720) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [timed!, const SizedBox(height: 12), report],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: timed!),
          const SizedBox(width: 14),
          Expanded(child: report),
        ],
      );
    },
  );
}
