import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/admin/pages/admin_member_list_page.dart';
import 'package:petnest_saas/features/admin/widgets/admin_member_directory_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'DirectoryPreview',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'desktop directory is dense and lazy and opens the correct member',
    (t) async {
      t.view.physicalSize = const Size(1600, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var selected = -1;
      final capture = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: capture,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'DirectoryPreview'),
            home: Scaffold(
              backgroundColor: AdminMemberDirectoryStyle.background,
              appBar: AppBar(title: const Text('會員管理')),
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '會員名冊 · 示意資料',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const AdminMemberDirectoryHeader(),
                    Expanded(
                      child: ListView.builder(
                        itemCount: 80,
                        itemBuilder: (context, i) => AdminMemberListCard(
                          shopId: 's',
                          liveAvatar: false,
                          onOpen: () => selected = i,
                          data: {
                            'userId': 'u$i',
                            'name': '會員${i.toString().padLeft(2, '0')}',
                            'phone': '0912345678',
                            'email': 'member$i@example.com',
                            'petCount': 2,
                            'bookingCount': 12,
                            'tags': i == 1 ? ['vip'] : [],
                            'blacklisted': i == 2,
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getSize(find.byType(AdminMemberDirectoryRow).first).height,
        lessThan(90),
      );
      expect(t.getBottomLeft(find.text('會員08')).dy, lessThan(1000));
      expect(find.text('會員79'), findsNothing);
      await t.tap(find.text('會員01'));
      expect(selected, 1);
      expect(t.takeException(), isNull);
      if (Platform.environment['ADMIN_MEMBER_DIRECTORY_PREVIEW'] != null) {
        await t.runAsync(() async {
          final img =
              await (capture.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          await File(
            Platform.environment['ADMIN_MEMBER_DIRECTORY_PREVIEW']!,
          ).writeAsBytes(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }
    },
  );
  testWidgets(
    'narrow member row keeps source and risk badges and supports large text',
    (t) async {
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final width in [320.0, 390.0, 900.0]) {
        t.view.physicalSize = Size(width, 1000);
        t.view.devicePixelRatio = 1;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 1000),
                  textScaler: const TextScaler.linear(1.6),
                ),
                child: SingleChildScrollView(
                  child: AdminMemberListCard(
                    shopId: 's',
                    liveAvatar: false,
                    onOpen: () {},
                    data: {
                      'userId': 'u',
                      'name': '長姓名會員測試顯示',
                      'phone': '0912345678',
                      'tags': ['vip'],
                      'blacklisted': true,
                      'source': 'admin',
                      'petCount': 12,
                      'bookingCount': 123,
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('黑名單'), findsOneWidget);
        expect(find.text('常客'), findsOneWidget);
        expect(find.text('手動會員'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'details rearrange existing sections without duplicating or hiding actions',
    (t) async {
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final width in [390.0, 1200.0, 2400.0]) {
        t.view.physicalSize = Size(width, 1600);
        t.view.devicePixelRatio = 1;
        var taps = 0;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminMemberDetailWorkspace(
                  overview: const SizedBox(height: 280, child: Text('聯絡資料')),
                  sections: [
                    for (final label in [
                      '點數',
                      '寵物',
                      '備註',
                      '優惠券',
                      '條款',
                      '訂單',
                      '操作紀錄',
                    ])
                      SizedBox(
                        height: 90,
                        child: TextButton(
                          onPressed: () => taps++,
                          child: Text(label),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        for (final label in ['點數', '寵物', '備註', '優惠券', '條款', '訂單', '操作紀錄']) {
          expect(find.text(label), findsOneWidget);
        }
        await t.tap(find.text('點數'));
        expect(taps, 1);
        if (width >= 1200) {
          expect(t.getSize(find.text('聯絡資料')).width, lessThan(500));
        }
        expect(t.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'existing inspection search filters pagination and member callback still work',
    (t) async {
      t.view.physicalSize = const Size(1200, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var loads = 0;
      String? opened;
      await t.pumpWidget(
        MaterialApp(
          home: AdminMemberListPage(
            shopId: 'shop-a',
            inspectionShop: const {},
            inspectionLoadPage: (cursor) async {
              loads++;
              return {
                'records': [
                  {
                    'path': cursor == null
                        ? 'shops/shop-a/members/a'
                        : 'shops/shop-a/members/b',
                    'data': {
                      'name': cursor == null ? '林小姐' : '陳先生',
                      'phone': cursor == null ? '0911111111' : '0922222222',
                      'source': 'app',
                      'tags': cursor == null ? ['vip'] : [],
                    },
                  },
                ],
                'next': cursor == null ? 'page-2' : null,
              };
            },
            onInspectionMember: (record) => opened = record['path'] as String,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('載入更多'));
      await t.pumpAndSettle();
      expect(loads, 2);
      expect(find.text('陳先生'), findsOneWidget);
      await t.enterText(find.byType(TextField), '林小姐');
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AdminMemberListCard),
          matching: find.text('林小姐'),
        ),
        findsOneWidget,
      );
      expect(find.text('陳先生'), findsNothing);
      await t.enterText(find.byType(TextField), '');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ChoiceChip, '常客'));
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AdminMemberListCard),
          matching: find.text('林小姐'),
        ),
        findsOneWidget,
      );
      expect(find.text('陳先生'), findsNothing);
      await t.tap(find.text('林小姐'));
      expect(opened, 'shops/shop-a/members/a');
      expect(t.takeException(), isNull);
    },
  );
}
