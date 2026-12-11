import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/shop_profile_security_card.dart';

void main() {
  for (final width in [320.0, 920.0]) {
    testWidgets('平台審核說明在 $width 寬清楚且沒有驗證器入口', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var help = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 1000),
              textScaler: const TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: ShopProfileSecurityCard(onHelp: () => help++),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('平台核准才生效'), findsOneWidget);
      expect(find.textContaining('可直接儲存'), findsOneWidget);
      expect(find.textContaining('驗證器'), findsNothing);
      await tester.tap(find.byTooltip('資料修改說明'));
      expect(help, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
