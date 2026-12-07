import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/widgets/booking_payment_proof_button.dart';
import 'package:petnest_saas/features/admin/widgets/admin_initial_payment_confirm_dialog.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_finance_section.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

Map<String, dynamic> data([String status = 'pending_review']) => {
  'status': 'pending',
  'paymentMethod': 'transfer',
  'payAmountType': 'deposit',
  'totalPrice': 3400,
  'depositAmount': 610,
  'paidAmount': 0,
  'depositStatus': status,
  'paymentProofCorrectionReason': '照片不是這筆轉帳',
  'bankName': '測試銀行',
  'accountName': '店家',
  'accountNumber': '123',
  'paymentProofs': [
    {
      'proofId': 'old',
      'purpose': 'deposit',
      'imageUrl': 'https://test/old.jpg',
    },
  ],
};
BookingDetailViewData view(Map<String, dynamic> value) =>
    BookingDetailViewData.fromBooking(data: value, docId: 'b');
void main() {
  test('only unconfirmed active initial transfer can be revised', () {
    expect(view(data()).canRevisePaymentProof, isTrue);
    for (final patch in [
      {'depositStatus': 'confirmed', 'depositPaid': true, 'paidAmount': 610},
      {'status': 'cancelled'},
      {'status': 'completed'},
      {'settlementConfirmed': true},
      {'payAmountType': 'full', 'paidAmount': 3400},
      {'paymentMethod': 'cash'},
    ]) {
      expect(
        view({...data(), ...patch}).canRevisePaymentProof,
        isFalse,
        reason: '$patch',
      );
    }
    expect(view(data('needs_correction')).showBankTransferForm, isTrue);
  });
  test(
    'old proof history is preserved and returned proofs are not pending review',
    () {
      final returned = {
        ...data('needs_correction'),
        'paymentProofs': [
          {
            'proofId': 'old',
            'purpose': 'deposit',
            'imageUrl': 'https://test/old.jpg',
            'reviewStatus': 'needs_correction',
            'reviewReason': '錯誤',
          },
        ],
      };
      expect(BookingPaymentProof.hasPendingReview(returned), isFalse);
      expect(BookingPaymentProof.records(returned).single.reviewReason, '錯誤');
      final updated = {
        ...data(),
        'paymentProofs': [
          {
            'proofId': 'old',
            'purpose': 'deposit',
            'imageUrl': 'https://test/old.jpg',
            'reviewStatus': 'superseded',
          },
          {
            'proofId': 'new',
            'purpose': 'deposit',
            'imageUrl': 'https://test/new.jpg',
          },
        ],
      };
      expect(BookingPaymentProof.records(updated).length, 2);
      expect(BookingPaymentProof.hasPendingReview(updated), isTrue);
    },
  );
  for (final width in [390.0, 1200.0]) {
    testWidgets('pending customer opens reupload form at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ShopFrontendThemeInherited(
          theme: ShopFrontendTheme.fallback,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingDetailFinanceSection(
                  view: view(data()),
                  bookingId: 'b',
                  shopFlags: const BookingDetailShopPaymentFlags(
                    catalog: ShopPaymentCatalog(
                      methods: [],
                      isDepositMode: true,
                      serviceType: 'stay',
                    ),
                  ),
                  last5Controller: controller,
                  loading: false,
                  creatingPayment: false,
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
      await tester.pumpAndSettle();
      final revise = find.byKey(const ValueKey('revise-payment-proof'));
      await Scrollable.ensureVisible(tester.element(revise), alignment: .3);
      await tester.pumpAndSettle();
      await tester.tap(revise);
      await tester.pumpAndSettle();
      expect(find.text('重新選擇付款照片'), findsOneWidget);
      expect(find.text('送出付款資料'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'owner correction action closes confirmation without confirming money',
    (tester) async {
      bool? result;
      bool correction = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => AdminInitialPaymentConfirmDialog(
                      choice: const InitialPaymentChoice(
                        purpose: 'deposit',
                        amount: 610,
                        settled: false,
                      ),
                      methodLabel: '銀行轉帳',
                      onRequestCorrection: () async {
                        correction = true;
                        return true;
                      },
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('initial-payment-request-correction')),
      );
      await tester.pumpAndSettle();
      expect(correction, isTrue);
      expect(result, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
