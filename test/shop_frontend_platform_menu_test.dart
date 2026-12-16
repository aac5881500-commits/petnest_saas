import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/member/widgets/member_support_links.dart';

void main() {
  testWidgets('dashboard entry depends on the supplied store access action', (
    tester,
  ) async {
    for (final permitted in [false, true]) {
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerPlatformMenu(
              onReturnToDashboard: permitted ? () => opened = true : null,
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('平台選單'));
      await tester.pumpAndSettle();
      expect(find.text('回平台首頁'), findsOneWidget);
      expect(find.text('回後台'), permitted ? findsOneWidget : findsNothing);
      if (permitted) {
        await tester.tap(find.text('回後台'));
        await tester.pumpAndSettle();
        expect(opened, isTrue);
      } else {
        await tester.tapAt(const Offset(400, 350));
        await tester.pumpAndSettle();
      }
    }
  });
}
