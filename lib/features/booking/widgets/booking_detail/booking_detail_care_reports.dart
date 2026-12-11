import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/daily_care_date_helper.dart';
import '../../../../core/models/daily_care_entitlement.dart';
import '../../../../core/models/daily_care_record_model.dart';
import '../../../../core/models/daily_care_setting_model.dart';
import '../../../../core/models/daily_care_stay_info.dart';
import '../../../../core/models/care_photo_category.dart';
import '../../../../core/services/daily_care_daycare_access.dart';
import '../../../../core/services/daily_care_record_service.dart';
import '../../pages/customer_daily_care_page.dart';
import '../../pages/customer_daily_care_photo_page.dart';
import 'booking_detail_view_data.dart';
import 'booking_detail_ui.dart';

class BookingDetailCareReports extends StatelessWidget {
  const BookingDetailCareReports({
    super.key,
    required this.view,
    required this.setting,
    required this.bookingId,
    this.recordsOverride,
  });
  final BookingDetailViewData view;
  final DailyCareSettingModel setting;
  final String bookingId;
  final Stream<List<DailyCareRecordModel>>? recordsOverride;
  static bool isAvailable(
    BookingDetailViewData view,
    DailyCareSettingModel setting,
  ) =>
      (view.isDaycare ? setting.daycareEnabled : setting.enabled) &&
      !DailyCareEntitlement.explicitlyNoReports(view.raw) &&
      {'checked_in', 'checked_out', 'completed'}.contains(view.status);

  @override
  Widget build(BuildContext context) {
    final stay = DailyCareStayInfo.fromBookingMap(
      view.raw,
      fallbackRoomName: view.roomName,
    );
    final dates = view.isDaycare
        ? [?DailyCareDaycareAccess.serviceCalendarDate(view.raw)]
        : stay
              .careDateKeys()
              .map(DailyCareDateHelper.parseDateKey)
              .whereType<DateTime>()
              .toList();
    final raw = view.raw['dailyCareEntitlement'];
    final entitlement = DailyCareEntitlement.fromMap(
      raw is Map ? Map<String, dynamic>.from(raw) : null,
    );
    final count = DailyCareEntitlement.hasExplicitFinalReports(view.raw)
        ? entitlement.finalReports
        : view.isDaycare
        ? setting.daycareSessionCount
        : setting.sessionCount;
    final total = dates.length * count;
    final theme = BookingDetailUi.of(context);
    return StreamBuilder<List<DailyCareRecordModel>>(
      stream:
          recordsOverride ??
          DailyCareRecordService.instance.streamBookingRecords(
            bookingId: bookingId,
            careDates: dates,
            sessionCount: count,
          ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const BookingDetailCard(child: Text('回報讀取失敗，請稍後重試。'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final records = snapshot.data!;
        DailyCareRecordModel? recordFor(DateTime date, int index) => records
            .where(
              (r) =>
                  DailyCareDateHelper.dateKey(r.recordDate) ==
                      DailyCareDateHelper.dateKey(date) &&
                  r.sessionIndex == index,
            )
            .firstOrNull;
        final completed = [
          for (final date in dates)
            for (var i = 0; i < count; i++)
              if (recordFor(date, i)?.countsAsCompleted == true) (date, i),
        ].length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BookingDetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BookingDetailSectionTitle('照護回報'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final stat in [
                        ('總場數', total),
                        ('已回報', completed),
                        ('待回報', total - completed),
                      ])
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${stat.$2}',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: theme.primary,
                                ),
                              ),
                              Text(
                                stat.$1,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : completed / total,
                    color: theme.primary,
                    backgroundColor: theme.iconSoft,
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.primary,
                side: BorderSide(color: theme.border),
              ),
              onPressed: () => Navigator.of(context).push(
                storefrontPageRoute<void>(
                  context,
                  builder: (_) => CustomerDailyCarePhotoPage(
                    shopId: view.shopId,
                    bookingId: bookingId,
                    roomName: view.roomName,
                    initialCategory: CarePhotoCategory.reports,
                  ),
                ),
              ),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('查看回報照片'),
            ),
            const SizedBox(height: 12),
            if (dates.isEmpty || count == 0)
              const BookingDetailCard(child: Text('這筆訂單目前沒有回報場次。')),
            for (final date in dates)
              BookingDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final scale = MediaQuery.textScalerOf(context).scale(1);
                        final preferred = (constraints.maxWidth / (100 * scale))
                            .floor()
                            .clamp(1, 4);
                        final columns = count.clamp(1, preferred);
                        final width =
                            (constraints.maxWidth - (columns - 1) * 8) /
                            columns;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var index = 0; index < count; index++)
                              Builder(
                                builder: (context) {
                                  final record = recordFor(date, index);
                                  final done =
                                      record?.countsAsCompleted == true;
                                  final label =
                                      entitlement
                                          .sessionLabelAt(index)
                                          .isNotEmpty
                                      ? entitlement.sessionLabelAt(index)
                                      : setting.sessionLabel(index);
                                  final tone = done
                                      ? theme.primary
                                      : theme.muted;
                                  return SizedBox(
                                    width: width,
                                    child: Material(
                                      key: ValueKey(
                                        'care-session-${DailyCareDateHelper.dateKey(date)}-$index',
                                      ),
                                      color: done
                                          ? theme.iconSoft
                                          : theme.background,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: done
                                              ? theme.primary.withValues(
                                                  alpha: .25,
                                                )
                                              : theme.border,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Tooltip(
                                        message: label,
                                        child: InkWell(
                                          onTap: done
                                              ? () => Navigator.of(context).push(
                                                  storefrontPageRoute<void>(
                                                    context,
                                                    builder: (_) =>
                                                        CustomerDailyCarePage(
                                                          shopId: view.shopId,
                                                          bookingId: bookingId,
                                                          roomName:
                                                              view.roomName,
                                                          initialDate: date,
                                                          initialSessionIndex:
                                                              index,
                                                        ),
                                                  ),
                                                )
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 12,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Icon(
                                                  done
                                                      ? Icons
                                                            .check_circle_outline
                                                      : Icons.schedule,
                                                  size: 20,
                                                  color: tone,
                                                ),
                                                const SizedBox(height: 8),
                                                SizedBox(
                                                  height: 36 * scale,
                                                  child: Text(
                                                    label,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: theme.text,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        done ? '已回報' : '待回報',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: tone,
                                                        ),
                                                      ),
                                                    ),
                                                    if (done)
                                                      Icon(
                                                        Icons.chevron_right,
                                                        size: 16,
                                                        color: tone,
                                                      ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
