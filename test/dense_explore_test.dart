import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/platform/widgets/dense_explore.dart';

class _Fixture extends StatefulWidget {
  const _Fixture({required this.actions});
  final List<String> actions;
  @override
  State<_Fixture> createState() => _FixtureState();
}

class _FixtureState extends State<_Fixture> {
  final search = TextEditingController();
  String category = '全部', city = '', sort = 'default';
  bool grid = true, openOnly = false;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: DenseExploreHeader(
                  search: search,
                  categories: const [
                    '全部',
                    '貓咪旅宿',
                    '狗狗旅宿',
                    '寵物美容',
                    '動物醫院',
                    '寵物賣場',
                  ],
                  cities: const ['新竹縣', '新竹市'],
                  category: category,
                  city: city,
                  sort: sort,
                  openOnly: openOnly,
                  grid: grid,
                  onSearch: () => setState(() {}),
                  onCategory: (v) => setState(() => category = v),
                  onCity: (v) => setState(() => city = v),
                  onSort: (v) => setState(() => sort = v),
                  onOpenOnly: (v) => setState(() => openOnly = v),
                  onGrid: (v) => setState(() => grid = v),
                  onMap: () => widget.actions.add('map'),
                  onMember: () => widget.actions.add('member'),
                  onReset: () => setState(() {
                    search.clear();
                    category = '全部';
                    city = '';
                    sort = 'default';
                    openOnly = false;
                  }),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                sliver: grid
                    ? SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent:
                              (MediaQuery.sizeOf(context).width - 34) /
                                  2 /
                                  1.75 +
                              22 +
                              47 * MediaQuery.textScalerOf(context).scale(1),
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => card(i),
                          childCount: 12,
                        ),
                      )
                    : SliverList.builder(
                        itemCount: 12,
                        itemBuilder: (_, i) => card(i),
                      ),
              ),
            ],
          ),
        ),
        DenseExploreNav(
          onExplore: () => widget.actions.add('explore'),
          onMap: () => widget.actions.add('map'),
          onFavorites: () => widget.actions.add('favorites'),
          onMember: () => widget.actions.add('member'),
        ),
      ],
    ),
  );
  Widget card(int i) => DenseExploreCard(
    name: i == 0 ? '測試店家・較長的完整店名' : '店家 ${i + 1}',
    area: '新竹縣・竹北市',
    services: '貓旅 · 狗旅 · 美容 +2',
    imageUrl: '',
    isOpen: i.isEven,
    list: !grid,
    hours: '10:00–20:00',
    onTap: () => widget.actions.add('shop'),
    onFavorite: () => widget.actions.add('favorite'),
  );
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    double width,
    double scale,
    List<String> actions,
  ) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      await (FontLoader(
        'PreviewTC',
      )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PreviewTC'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(
          key: const ValueKey('dense-capture'),
          child: _Fixture(actions: actions),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 390.0, 500.0, 768.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('dense grid and list fit $width at text $scale', (
        tester,
      ) async {
        await pump(tester, width, scale, []);
        expect(tester.takeException(), isNull);
        if (scale == 1) {
          expect(
            tester.getRect(find.byType(DenseExploreHeader)).height,
            lessThan(160),
          );
        }
        await tester.ensureVisible(find.byTooltip('切換列表'));
        await tester.tap(find.byTooltip('切換列表'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<DenseExploreCard>(find.byType(DenseExploreCard).first)
              .list,
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
    'category city sort search and filter sheet update real controls',
    (tester) async {
      await pump(tester, 390, 1, []);
      await tester.tap(find.text('美容'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DenseExploreHeader>(find.byType(DenseExploreHeader))
            .category,
        '寵物美容',
      );
      await tester.tap(find.byTooltip('選擇縣市').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('新竹縣').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DenseExploreHeader>(find.byType(DenseExploreHeader)).city,
        '新竹縣',
      );
      await tester.tap(find.byTooltip('篩選店家'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('營業中優先').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('套用篩選'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<DenseExploreHeader>(find.byType(DenseExploreHeader)).sort,
        'open',
      );
      await tester.enterText(find.byType(TextField), '竹北');
      await tester.tap(find.byTooltip('篩選店家'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清除全部條件'));
      await tester.pumpAndSettle();
      final header = tester.widget<DenseExploreHeader>(
        find.byType(DenseExploreHeader),
      );
      expect(header.search.text, isEmpty);
      expect(header.city, '');
      expect(header.category, '全部');
      expect(header.sort, 'default');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'favorites do not accidentally open shop and bottom navigation routes',
    (tester) async {
      final actions = <String>[];
      await pump(tester, 390, 1, actions);
      await tester.tap(find.byTooltip('收藏店家').first);
      expect(actions, ['favorite']);
      await tester.tap(find.text('測試店家・較長的完整店名'));
      expect(actions.last, 'shop');
      await tester.tap(find.text('地圖'));
      await tester.tap(find.text('我的'));
      expect(actions.sublist(2), ['map', 'member']);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('capture final compact layout', (tester) async {
    await pump(tester, 390, 1, []);
    final output = const String.fromEnvironment('DENSE_EXPLORE_CAPTURE');
    if (output.isEmpty) return;
    for (final mode in ['grid', 'list']) {
      if (mode == 'list') {
        await tester.ensureVisible(find.byTooltip('切換列表'));
        await tester.tap(find.byTooltip('切換列表'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
        await tester.pumpAndSettle();
      }
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('dense-capture')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$output-$mode.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }
    expect(tester.takeException(), isNull);
  });
}
