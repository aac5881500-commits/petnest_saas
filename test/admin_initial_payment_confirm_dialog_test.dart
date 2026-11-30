import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/features/admin/widgets/admin_initial_payment_confirm_dialog.dart';

void main() {
  testWidgets('唯讀金額在窄版放大文字仍可返回或確認入帳', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final full in [false, true]) {
      bool? result;
      final choice = InitialPaymentChoice(
        purpose: full ? 'full' : 'deposit',
        amount: 2800,
        settled: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => AdminInitialPaymentConfirmDialog(
                      choice: choice,
                      methodLabel: '店內付款',
                    ),
                  );
                },
                child: const Text('開啟'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('開啟'));
      await tester.pumpAndSettle();
      expect(find.text('NT\$ 2800'), findsOneWidget);
      expect(find.text('店內付款'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('調整結算'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('返回'));
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
      await tester.tap(find.text('開啟'));
      await tester.pumpAndSettle();
      final confirm = find.byKey(const Key('initial-payment-confirm-submit'));
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    }
  });
}
