import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_catalog_toolbar.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_business_status_card.dart';

void main() {
  for (final width in [320.0, 1440.0]) {
    testWidgets('分類、搜尋與重設在 $width 寬度可操作', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final search = TextEditingController(text: '罐頭');
      addTearDown(search.dispose);
      String? selected;
      bool reset = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StoreCatalogToolbar(
              search: search,
              category: '',
              sort: 'default',
              filter: 'all',
              categories: {'food': '主食罐'},
              counts: {'all': 2},
              shown: 2,
              total: 5,
              onSearch: (_) {},
              onCategory: (value) => selected = value,
              onSort: (_) {},
              onFilter: (_) {},
              onReset: () => reset = true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('全部分類'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('主食罐').last);
      await tester.pumpAndSettle();
      expect(selected, 'food');
      await tester.tap(find.byTooltip('清除搜尋'));
      expect(search.text, isEmpty);
      await tester.tap(find.text('重設條件'));
      expect(reset, isTrue);
      expect(find.text('顯示 2 / 5 項商品'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('狀態儲存失敗後選單恢復伺服器原值', (tester) async {
    Widget view(bool saving) => MaterialApp(
      home: Scaffold(
        body: StoreBusinessControls(
          entitled: true,
          status: 'open',
          canManage: true,
          saving: saving,
          onChanged: (_) {},
          onContact: () {},
        ),
      ),
    );
    await tester.pumpWidget(view(false));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('暫停接單・保留商品瀏覽').last);
    await tester.pumpAndSettle();
    await tester.pumpWidget(view(true));
    await tester.pumpWidget(view(false));
    final state = tester.state<FormFieldState<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(state.value, 'open');
  });
}
