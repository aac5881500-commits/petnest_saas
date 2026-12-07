import 'package:flutter/material.dart';
import '../../../core/models/daily_care_date_helper.dart';
import '../../../core/models/shop_frontend_theme.dart';

class BookingStayDateCards extends StatelessWidget {
  const BookingStayDateCards({
    super.key,
    required this.startLabel,
    required this.endLabel,
    required this.start,
    required this.end,
    this.startTime,
    this.endTime,
    this.today,
    this.compact = false,
    this.unifiedStyle = false,
  });
  final bool compact;
  final bool unifiedStyle;
  final String startLabel, endLabel;
  final DateTime? start, end, today;
  final String? startTime, endTime;
  @override
  Widget build(BuildContext context) {
    final theme = ShopFrontendTheme.of(context);
    final day = today ?? DailyCareDateHelper.todayInTaipei();
    bool matches(DateTime? value) =>
        value != null &&
        DailyCareDateHelper.calendarDateInTaipei(value) ==
            DailyCareDateHelper.dateOnly(day);
    Widget cell(bool arrival) {
      final active = matches(arrival ? start : end);
      final accent = unifiedStyle
          ? theme.primaryColor
          : arrival
          ? const Color(0xFF447760)
          : const Color(0xFFA4563D);
      final ink = unifiedStyle
          ? theme.titleColor
          : active
          ? accent
          : const Color(0xFF273349);
      final time = arrival ? startTime : endTime;
      return Container(
        key: ValueKey(
          arrival ? 'booking-stay-arrival-card' : 'booking-stay-departure-card',
        ),
        padding: EdgeInsets.all(compact ? 9 : 13),
        decoration: BoxDecoration(
          color: unifiedStyle
              ? Color.alphaBlend(
                  accent.withValues(alpha: active ? .09 : .035),
                  theme.cardColor,
                )
              : active
              ? (arrival ? const Color(0xFFEDF5E9) : const Color(0xFFFFEEE1))
              : (arrival ? const Color(0xFFF1F6ED) : const Color(0xFFFFF1E7)),
          gradient: !unifiedStyle && active
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    arrival ? const Color(0xFFEDF5E9) : const Color(0xFFFFEEE1),
                    Colors.white,
                  ],
                )
              : null,
          boxShadow: unifiedStyle
              ? null
              : [
                  BoxShadow(
                    color: accent.withValues(alpha: active ? .09 : .025),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
          borderRadius: BorderRadius.circular(15),

          border: Border.all(
            color: active
                ? accent.withValues(alpha: .55)
                : unifiedStyle
                ? theme.borderColor.withValues(alpha: .75)
                : const Color(0xFFDFE3EB),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(compact ? 4 : 5),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: active ? .14 : .07),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    arrival ? Icons.login_rounded : Icons.logout_rounded,
                    size: compact ? 12 : 15,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  arrival ? '入住' : '退房',
                  style: TextStyle(
                    color: ink,
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              arrival ? startLabel : endLabel,
              style: TextStyle(
                fontSize: compact
                    ? 16
                    : unifiedStyle
                    ? 18
                    : 19,
                letterSpacing: .15,
                height: 1.2,
                fontWeight: unifiedStyle ? FontWeight.w700 : FontWeight.w800,
                color: ink,
              ),
            ),
            if (time != null && time.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 13,
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: cell(true)),
        SizedBox(width: compact ? 8 : 10),
        Expanded(child: cell(false)),
      ],
    );
  }
}
