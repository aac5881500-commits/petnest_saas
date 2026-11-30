import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/features/admin/widgets/admin_booking_action_section.dart';

void main() {
  testWidgets('手機與電腦帳務區可取消入住中的測試訂單，鎖單後隱藏', (tester) async {
    var called = 0;
    Future<void> noop() async {}
    for (final width in [390.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(width, 850));
      for (final locked in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdminBookingActionSection(
                data: {'assignStatus': 'assigned', 'settlementLocked': locked},
                status: 'checked_in',
                depositAmount: 3600,
                depositPaid: true,
                chrome: AdminBookingActionChrome.finance,
                onAssignRoom: noop,
                onChangeRoom: noop,
                onConfirmBooking: noop,
                onConfirmDeposit: noop,
                onCancelBooking: () async {
                  called++;
                },
                onCheckIn: noop,
                onCheckOut: noop,
              ),
            ),
          ),
        );
        expect(find.text('取消訂單'), locked ? findsNothing : findsOneWidget);
        expect(find.text('辦理退房／結算'), findsNothing);
        if (!locked) await tester.tap(find.text('取消訂單'));
        expect(tester.takeException(), isNull);
      }
    }
    expect(called, 2);
    await tester.binding.setSurfaceSize(null);
  });

  test(
    'temporary cancellation appears after check in but not after locking or checkout',
    () {
      bool cancel(String status, {bool locked = false}) =>
          stayBookingActionFlags(
            data: {'assignStatus': 'assigned', 'settlementLocked': locked},
            status: status,
            depositAmount: 0,
            depositPaid: true,
          ).cancel;
      expect(cancel('checked_in'), isTrue);
      expect(cancel('checked_in', locked: true), isFalse);
      expect(cancel('checked_out'), isFalse);
      expect(cancel('completed'), isFalse);
      expect(cancel('cancelled'), isFalse);
      expect(cancel('confirmed'), isTrue);
    },
  );
}
