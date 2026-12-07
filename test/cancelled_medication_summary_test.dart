import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/medication/medication_widgets.dart';
import 'package:petnest_saas/features/member/widgets/member_booking_card.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

void main() {
  test(
    'cancelled variants suppress pending medicine without deleting history',
    () {
      for (final status in [
        'cancelled',
        'no_show',
        'rejected',
        'expired',
        'refused',
      ]) {
        final data = {
          'status': status,
          'medication': {'state': 'requested'},
        };
        expect(bookingMedicationListSummary(data), isNull);
        expect(data['medication'], isNotNull);
      }
      expect(
        bookingMedicationListSummary({
          'status': 'checked_in',
          'medication': {'state': 'confirmed'},
        }),
        contains('雙方已確認'),
      );
      expect(
        bookingMedicationListSummary({
          'status': 'completed',
          'medication': {'state': 'confirmed', 'finalized': true},
        }),
        contains('已結算'),
      );
    },
  );
  testWidgets(
    'cancelled member card removes pending medication label; active keeps it',
    (tester) async {
      for (final status in ['cancelled', 'confirmed']) {
        final data = <String, dynamic>{
          'status': status,
          'shopName': '測試旅館',
          'customerName': '王小明',
          'roomTypeName': '標準房',
          'startDate': '2026-12-01',
          'endDate': '2026-12-03',
          'totalPrice': 3000,
          'bookingKind': 'accommodation',
          'medication': {'state': 'requested'},
        };
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MemberBookingCard(
                  view: BookingDetailViewData.fromBooking(
                    data: data,
                    docId: 'b',
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          find.textContaining('用藥協助'),
          status == 'cancelled' ? findsNothing : findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
