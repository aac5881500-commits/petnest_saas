import 'package:petnest_saas/features/medication/care_task_dialog.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_date_helper.dart';
import 'package:petnest_saas/core/models/daily_care_entitlement.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_item.dart';
import 'package:petnest_saas/core/models/daily_care_report_center_snapshot.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/features/admin/widgets/booking_report_reminder.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_schedule.dart';

void main() {
  test(
    'confirmed initial deposit does not hide pending legacy balance proof',
    () {
      expect(
        BookingPaymentProof.hasPendingReview({
          'totalAmount': 2000,
          'paidAmount': 500,
          'depositPaid': true,
          'depositPaidAt': DateTime(2026, 1, 1),
          'settlementTopUpTransferImageUrl': 'https://example.com/balance.jpg',
        }),
        true,
      );
    },
  );
  test('full payment hides old unconfirmed initial proof metadata', () {
    expect(
      BookingPaymentProof.hasPendingReview({
        'payAmountType': 'full',
        'totalAmount': 4000,
        'paidAmount': 4000,
        'paymentProofs': [
          {
            'proofId': 'old',
            'purpose': 'full',
            'imageUrl': 'https://example.com/p.jpg',
          },
        ],
      }),
      false,
    );
  });
  testWidgets('沒有回報場次時不顯示空提示或查看入口', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingReportReminder(
            shopId: 's',
            bookingId: 'b',
            booking: const {},
            canOperate: true,
            snapshotStream: Stream.value(DailyCareReportCenterSnapshot.empty),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('booking-report-reminder')), findsNothing);
    expect(find.text('每日照護回報'), findsNothing);
    expect(find.text('查看本筆回報'), findsNothing);
  });
  testWidgets('report reminder opens shared order care workspace directly', (
    tester,
  ) async {
    CareReportTarget? target;
    await tester.pumpWidget(
      MaterialApp(
        home: CareReportWorkspace(
          open: (value) => target = value,
          child: Scaffold(
            body: BookingReportReminder(
              shopId: 'shop1',
              bookingId: 'booking1',
              booking: const {},
              canOperate: false,
              snapshotStream: Stream.value(
                DailyCareReportCenterSnapshot.fromItems([
                  DailyCareReportCenterItem(
                    id: 'r',
                    shopId: 'shop1',
                    bookingId: 'booking1',
                    sessionIndex: 0,
                    sessionName: '第1場',
                    recordDate: DailyCareDateHelper.todayInTaipei(),
                    entitlement: const DailyCareEntitlement(
                      enabled: true,
                      finalReports: 1,
                    ),
                    isCompleted: true,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看本筆回報'));
    await tester.pumpAndSettle();
    expect(target?.shopId, 'shop1');
    expect(target?.bookingId, 'booking1');
    expect(target?.taskKey, isNull);
    expect(target?.canManage, false);
    expect(find.text('本筆訂單回報'), findsNothing);
  });
  testWidgets(
    'confirmed proof hides summary but remains in finance; new pending proof reappears',
    (tester) async {
      final paid = {
        'paymentProofs': [
          {
            'proofId': 'p',
            'imageUrl': 'https://example.com/p.jpg',
            'confirmedAt': DateTime(2026, 1, 1),
          },
        ],
      };
      expect(BookingPaymentProof.hasPendingReview(paid), false);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingPaymentProofButton(data: paid, summary: true),
          ),
        ),
      );
      expect(find.byType(OutlinedButton), findsNothing);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: BookingPaymentProofButton(data: paid)),
        ),
      );
      expect(find.text('查看付款回傳照片'), findsOneWidget);
      final pending = {
        ...paid,
        'paymentProofs': [
          ...(paid['paymentProofs'] as List),
          {'proofId': 'new', 'imageUrl': 'https://example.com/new.jpg'},
        ],
      };
      expect(BookingPaymentProof.hasPendingReview(pending), true);
    },
  );
  testWidgets(
    'order reminders show pending reports without timed care and update after completion',
    (tester) async {
      final stream = StreamController<DailyCareReportCenterSnapshot>();
      addTearDown(stream.close);
      final day = DailyCareDateHelper.todayInTaipei();
      final entry = DailyCareReportCenterItem(
        id: 'r',
        shopId: 's',
        bookingId: 'b',
        sessionIndex: 0,
        sessionName: '第1場',
        recordDate: day,
        entitlement: const DailyCareEntitlement(enabled: true, finalReports: 1),
      );
      int opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingReportReminder(
              shopId: 's',
              bookingId: 'b',
              booking: const {},
              canOperate: true,
              snapshotStream: stream.stream,
              onOpen: () => opened++,
            ),
          ),
        ),
      );
      stream.add(DailyCareReportCenterSnapshot.fromItems([entry]));
      await tester.pumpAndSettle();
      expect(find.textContaining('待回報 1 場'), findsOneWidget);
      await tester.tap(find.text('填寫本筆回報'));
      expect(opened, 1);
      stream.add(
        DailyCareReportCenterSnapshot.fromItems([
          entry.copyWith(isCompleted: true),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('今日 1 / 1 場已完成'), findsOneWidget);
    },
  );
  testWidgets('desktop reminders side by side and phone stacked', (
    tester,
  ) async {
    for (final width in [1200.0, 393.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BookingCareReminderColumns(
              timed: SizedBox(height: 100, child: Text('用藥')),
              report: SizedBox(height: 100, child: Text('回報')),
            ),
          ),
        ),
      );
      final a = tester.getTopLeft(find.text('用藥')),
          b = tester.getTopLeft(find.text('回報'));
      if (width > 720) {
        expect(b.dx, greaterThan(a.dx));
        expect(b.dy, a.dy);
      } else {
        expect(b.dy, greaterThan(a.dy));
      }
      expect(tester.takeException(), isNull);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  testWidgets(
    'same minute medication and play both appear as independent reminders',
    (tester) async {
      final time = DateTime.now().add(const Duration(days: 1));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdminBookingSchedule(
                data: const AdminBookingScheduleData(
                  shopId: '',
                  bookingId: 'b',
                  booking: {'status': 'checked_in'},
                  canEdit: false,
                ),
                view: AdminBookingScheduleView.next,
                entries: [
                  BookingScheduleEntry(
                    kind: BookingScheduleKind.medication,
                    time: time,
                    title: '口服藥',
                  ),
                  BookingScheduleEntry(
                    kind: BookingScheduleKind.service,
                    time: time,
                    title: '陪玩',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('· 用藥'), findsOneWidget);
      expect(find.textContaining('· 照護'), findsOneWidget);
      expect(find.textContaining('口服藥'), findsOneWidget);
      expect(find.textContaining('陪玩'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
