import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/daily_care_date_helper.dart';
import 'package:petnest_saas/shared/widgets/booking_calendar.dart';
import 'package:petnest_saas/features/shop/widgets/booking/front_calendar_payload.dart';

class AdminBookingDateSection extends StatefulWidget {
  const AdminBookingDateSection({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.loadCalendar,
    required this.onRangeChanged,
    required this.theme,
    this.today,
  });
  final DateTime? startDate, endDate, today;
  final HomeThemeModel theme;
  final Future<FrontCalendarPayload> Function(DateTime month) loadCalendar;
  final void Function(DateTime? start, DateTime? end) onRangeChanged;
  @override
  State<AdminBookingDateSection> createState() =>
      _AdminBookingDateSectionState();
}

class _AdminBookingDateSectionState extends State<AdminBookingDateSection> {
  late DateTime month;
  late Future<FrontCalendarPayload> payload;
  DateTime get today => widget.today ?? DailyCareDateHelper.todayInTaipei();
  @override
  void initState() {
    super.initState();
    final date = widget.startDate ?? today;
    month = DateTime(date.year, date.month);
    payload = widget.loadCalendar(month);
  }

  void _monthChanged(DateTime value) {
    setState(() {
      month = value;
      payload = widget.loadCalendar(value);
    });
  }

  void _tap(DateTime value) {
    final day = DateTime(value.year, value.month, value.day);
    final start = widget.startDate;
    if (start == null || widget.endDate != null || !day.isAfter(start)) {
      widget.onRangeChanged(day, null);
    } else {
      widget.onRangeChanged(start, day);
    }
  }

  String _date(DateTime? value) =>
      value == null ? '尚未選擇' : '${value.month} 月 ${value.day} 日';
  @override
  Widget build(BuildContext context) {
    final home = widget.theme;
    final selected = widget.startDate != null && widget.endDate != null;
    final nights = selected
        ? widget.endDate!.difference(widget.startDate!).inDays
        : 0;
    Widget dateCard(bool arrival) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: home.primaryColor.withValues(alpha: .045),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: home.primaryColor.withValues(alpha: .17)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  arrival ? Icons.login_rounded : Icons.logout_rounded,
                  size: 17,
                  color: home.primaryColor,
                ),
                const SizedBox(width: 6),
                Text(
                  arrival ? '入住日期' : '退房日期',
                  style: TextStyle(
                    fontSize: 12,
                    color: home.textColor.withValues(alpha: .65),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _date(arrival ? widget.startDate : widget.endDate),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: home.textColor,
              ),
            ),
            if ((arrival ? widget.startDate : widget.endDate) != null)
              Text(
                '${(arrival ? widget.startDate : widget.endDate)!.year} 年',
                style: TextStyle(
                  fontSize: 11,
                  color: home.textColor.withValues(alpha: .55),
                ),
              ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '安排住宿日期',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: home.textColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          selected
              ? '日期已選好，確認後即可選擇房型。'
              : widget.startDate == null
              ? '先點入住日期，再點退房日期。'
              : '接著選擇退房日期。',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: home.textColor.withValues(alpha: .65),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: home.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: home.cardBorderColor),
          ),
          child: FutureBuilder<FrontCalendarPayload>(
            future: payload,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Text('月曆暫時無法載入，請再試一次。'),
                      TextButton.icon(
                        onPressed: () => _monthChanged(month),
                        icon: const Icon(Icons.refresh),
                        label: const Text('重新載入'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData ||
                  snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 320,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data!;
              return BookingCalendar(
                key: ValueKey(
                  'manual-inline-calendar-${month.year}-${month.month}',
                ),
                initialMonth: month,
                firstDate: today,
                lastDate: today.add(const Duration(days: 365)),
                rangeStart: widget.startDate,
                rangeEnd: widget.endDate,
                blockedDateKeys: data.blockedDateKeys,
                blockedDateReasons: data.blockedDateReasons,
                unbookableDateKeys: data.unbookableDateKeys,
                specialOpenDateKeys: data.specialOpenDateKeys,
                remainingRoomsMap: data.remainingRoomsMap,
                compactCells: true,
                accentColor: home.primaryColor,
                backgroundColor: home.cardColor,
                onMonthChanged: _monthChanged,
                onDayTap: _tap,
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dateCard(true),
            const SizedBox(width: 10),
            dateCard(false),
          ],
        ),
        if (selected)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: home.primaryColor.withValues(alpha: .075),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.nights_stay_outlined,
                  color: home.primaryColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '這次住宿',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: home.textColor,
                    ),
                  ),
                ),
                Text(
                  '$nights 晚',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: home.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          '休假日、滿房與剩餘房數沿用店家預約設定。重新點日期可重選區間。',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: home.textColor.withValues(alpha: .55),
          ),
        ),
      ],
    );
  }
}
