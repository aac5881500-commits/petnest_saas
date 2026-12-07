import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_finance_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

void main() {
  for (final width in [390.0, 1200.0]) {
    testWidgets('客戶合併單一卡片顯示加購，應收已收尾款各一次 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final input = TextEditingController();
      addTearDown(input.dispose);
      final view = BookingDetailViewData.fromBooking(
        docId: 'b',
        data: {
          'status': 'checked_out',
          'settlementConfirmed': true,
          'paymentMethod': 'cash',
          'settlementTopUpMethod': 'cash',
          'quotedTotalPrice': 2600,
          'totalPrice': 3600,
          'paidAmount': 3500,
          'manualAdjust': 800,
          'medication': {
            'advanceAmount': 900,
            'finalized': true,
            'finalAmount': 200,
          },
          'extraCharges': [
            {'id': 'medication', 'title': '用藥協助', 'amount': 200},
          ],
          'addons': [
            {'name': '專屬照護安排', 'price': 200, 'count': 2, 'total': 400},
          ],
        },
      );
      await tester.pumpWidget(
        ShopFrontendThemeInherited(
          theme: ShopFrontendTheme.fallback,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingDetailFinanceSection(
                  view: view,
                  bookingId: 'b',
                  shopFlags: const BookingDetailShopPaymentFlags(
                    catalog: ShopPaymentCatalog(
                      methods: [],
                      isDepositMode: false,
                      serviceType: 'accommodation',
                    ),
                  ),
                  last5Controller: input,
                  loading: false,
                  creatingPayment: false,
                  showFeeDetailsInitially: true,
                  onUploadImage: () {},
                  onSubmitDeposit: () {},
                  onDeleteTransferImage: (_) {},
                  onPayOnline: () {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('費用與付款'), findsOneWidget);
      expect(find.text('費用明細'), findsNothing);
      expect(find.text('NT\$ 3600'), findsOneWidget);
      expect(find.text('NT\$ 3500'), findsOneWidget);
      expect(find.text('NT\$ 100'), findsOneWidget);
      expect(find.text('專屬照護安排'), findsNothing);
      await tester.tap(find.text('加值服務'));
      await tester.pumpAndSettle();
      expect(find.text('專屬照護安排'), findsOneWidget);
      expect(find.textContaining('單價 NT\$ 200 × 2'), findsOneWidget);
      expect(find.text('原列預估費用（對帳，不再加總）'), findsNothing);
      await tester.ensureVisible(find.text('用藥費用'));
      await tester.tap(find.text('用藥費用'));
      await tester.pumpAndSettle();
      expect(find.text('原列預估費用（對帳，不再加總）'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
