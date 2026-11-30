import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/widgets/stay_booking_preparation_dialogs.dart';

void main() {
  testWidgets('分房提醒能稍後處理或直接開分房，已分房不重複提醒', (tester) async {
    var assigned = 0;
    final booking = <String, dynamic>{'status': 'confirmed'};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => remindStayRoomAssignment(
                context: context,
                booking: booking,
                successMessage: '訂金已確認入帳',
                onAssignRoom: () async {
                  assigned++;
                },
              ),
              child: const Text('確認成功'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('確認成功'));
    await tester.pumpAndSettle();
    expect(find.text('接下來請安排房間'), findsOneWidget);
    expect(find.textContaining('訂金已確認入帳'), findsOneWidget);
    await tester.tap(find.text('稍後安排'));
    await tester.pumpAndSettle();
    expect(assigned, 0);
    await tester.tap(find.text('確認成功'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即分房'));
    await tester.pumpAndSettle();
    expect(assigned, 1);
    booking.addAll({
      'assignStatus': 'assigned',
      'roomId': 'r',
      'roomName': 'A01',
    });
    await tester.tap(find.text('確認成功'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets('手機核對入口與飼主待確認提示，不會自動辦理入住', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var reviews = 0;
    final b = <String, dynamic>{
      'medication': {'state': 'pending_shop'},
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => remindStayMedicationReview(
                context: context,
                booking: b,
                onReview: () async {
                  reviews++;
                },
              ),
              child: const Text('入住'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('入住'));
    await tester.pumpAndSettle();
    expect(find.text('入住前請先核對用藥'), findsOneWidget);
    await tester.tap(find.text('返回訂單'));
    await tester.pumpAndSettle();
    expect(reviews, 0);
    await tester.tap(find.text('入住'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('前往核對用藥'));
    await tester.pumpAndSettle();
    expect(reviews, 1);
    b['medication'] = {'state': 'pending_customer'};
    await tester.tap(find.text('入住'));
    await tester.pumpAndSettle();
    expect(find.text('用藥安排等待飼主確認'), findsOneWidget);
    expect(find.text('前往核對用藥'), findsNothing);
    await tester.tap(find.text('返回訂單'));
    await tester.pumpAndSettle();
    expect(reviews, 1);
    expect(tester.takeException(), isNull);
  });
}
