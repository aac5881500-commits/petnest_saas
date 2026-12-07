import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/booking/widgets/booking_refund_request_sheet.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_summary_card.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

void main() {
  testWidgets(
    'review and paid customers keep cancel entry that opens contact notice',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final state in ['pending_review', 'confirmed']) {
        var cancelled = false;
        var contacted = false;
        final view = BookingDetailViewData.fromBooking(
          data: {
            'status': state == 'confirmed' ? 'confirmed' : 'pending',
            'depositStatus': state,
          },
          docId: 'test',
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingDetailSummaryCard(
                  key: ValueKey(state),
                  view: view,
                  onCancel: () => cancelled = true,
                  onContactShop: () {},
                  onRequestRefund: () => contacted = true,
                ),
              ),
            ),
          ),
        );
        final cancel = find.widgetWithText(OutlinedButton, '取消訂單');
        await tester.ensureVisible(cancel);
        await tester.tap(cancel);
        expect(contacted, isTrue);
        expect(cancelled, isFalse);
      }
    },
  );

  for (final scenario in ['published', 'missing', 'disabled', 'failed']) {
    testWidgets('notice keeps contact buttons usable with $scenario policy', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var contact = false;
      var message = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingCancellationNotice(
              key: ValueKey(scenario),
              paymentUnderReview: true,
              loadPolicy: () async {
                if (scenario == 'failed') throw StateError('offline');
                if (scenario == 'missing') return null;
                return {
                  'enabled': scenario != 'disabled',
                  'title': '本店退款說明',
                  'description': '請提供訂單編號',
                  'body': '依雙方確認後辦理退款',
                  'refundPolicyVersion': 2,
                };
              },
              onGoToMessages: () => message = true,
              onContactShop: () => contact = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('取消訂單・請聯絡店家'), findsOneWidget);
      expect(find.textContaining('目前由店家核對中'), findsOneWidget);
      if (scenario == 'published') {
        expect(find.text('本店退款說明'), findsOneWidget);
        expect(find.text('請提供訂單編號'), findsOneWidget);
        expect(find.text('依雙方確認後辦理退款'), findsOneWidget);
      } else {
        expect(find.text('依雙方確認後辦理退款'), findsNothing);
      }
      await tester.tap(find.widgetWithText(FilledButton, '聯絡店家'));
      await tester.tap(find.widgetWithText(OutlinedButton, '前往訂單留言'));
      expect(contact, isTrue);
      expect(message, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
