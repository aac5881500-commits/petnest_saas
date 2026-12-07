import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/shop_house_appearance.dart';
import 'package:petnest_saas/features/auth/widgets/shop_home_templates.dart';
import 'package:petnest_saas/features/auth/widgets/shop_entry_panel.dart';

ShopEntryPanel panel(
  String id, {
  VoidCallback? enter,
  VoidCallback? editMedia,
  bool edit = true,
  bool details = false,
  Future<Map<String, int>>? stats,
  List<String> galleryUrls = const [],
}) => ShopEntryPanel(
  galleryUrls: galleryUrls,
  shopName: '暖日・貓咪旅宿與毛孩生活空間（長店名測試）',
  shopId: 'SHOP0018',
  shopCode: 'SHOP0018',
  businessType: '貓咪旅館・狗狗旅館・寵物美容・動物醫院・寵物賣場',
  city: '新竹縣',
  district: '竹北市',
  role: edit ? '店主' : '員工',
  coverUrl: '',
  logoUrl: '',
  isOpenNow: true,
  isPublic: false,
  enabledModules: const ['cat_hotel'],
  openTime: '10:00',
  closeTime: '20:00',
  licenseNumber: '',
  taxId: '',
  updatedAt: null,
  onEnter: enter ?? () {},
  onEditMedia: editMedia ?? () {},
  allowPhotoHint: edit,
  showDetails: details,
  statsFuture:
      stats ??
      Future.value({
        'pendingOrders': 0,
        'transferUploadedOrders': 4,
        'memberCount': 7,
      }),
  houseAppearance: ShopHouseAppearance(homeTemplateId: id),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in {
      'KleeOne': 'assets/fonts/KleeOne-Regular.ttf',
      'NotoSerifTC': 'assets/fonts/NotoSerifTC-VariableFont_wght.ttf',
      'NotoSansTC': 'assets/fonts/NotoSansTC-VariableFont_wght.ttf',
      'jfOpenHuninn': 'assets/fonts/jf-openhuninn-2.1.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });

  testWidgets(
    'shop details are visible without expanding and retain media editing',
    (tester) async {
      var edits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: panel('glass', details: true, editMedia: () => edits++),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final details = find.byKey(
        const ValueKey('template-shop-details-SHOP0018'),
      );
      await tester.ensureVisible(details);
      expect(
        find.descendant(of: details, matching: find.byType(ExpansionTile)),
        findsNothing,
      );
      expect(
        find.descendant(of: details, matching: find.text('店家編號 SHOP0018')),
        findsOneWidget,
      );
      expect(find.text('未公開'), findsWidgets);
      final media = find.text('店家照片與 LOGO').last;
      await tester.ensureVisible(media);
      await tester.tap(media);
      expect(edits, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('all template headers fit narrow phones with enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final t in ShopHomeTemplate.all) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: Scaffold(
              body: ShopHomePreviewFrame(template: t, child: const SizedBox()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: t.id);
    }
  });
  test('template ID survives media edits, modes and serialization', () {
    final appearance = ShopHouseAppearance.fromMap({
      'homeTemplateId': 'sage',
      'roofAssetId': 'roof',
      'mode': 'house',
    });
    final changed = appearance
        .copyWith(mode: 'minimal_plain')
        .withPlacement('roof', 'new');
    expect(changed.homeTemplateId, 'sage');
    expect(ShopHouseAppearance.fromMap(changed.toMap()).homeTemplateId, 'sage');
    expect(ShopHouseAppearance.fromMap(null).homeTemplateId, '');
    expect(ShopHomeTemplate.find('unknown'), isNull);
    expect(ShopHomeTemplate.all.map((t) => t.id).toSet().length, 16);
  });

  testWidgets(
    'all 16 templates fit small phone, tablet, desktop and enlarged text',
    (tester) async {
      for (final width in [320.0, 390.0, 820.0, 1400.0]) {
        tester.view.resetPhysicalSize();
        tester.view.physicalSize = Size(width, 1200);
        tester.view.devicePixelRatio = 1;
        for (final scale in [1.0, 1.8]) {
          for (final template in ShopHomeTemplate.all) {
            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 1200),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Scaffold(
                    body: SingleChildScrollView(child: panel(template.id)),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${template.id} / $width / $scale',
            );
            expect(
              find.byKey(ValueKey('shop-home-template-${template.id}')),
              findsOneWidget,
            );
            expect(find.text('7'), findsOneWidget);
            expect(find.text('未公開'), findsOneWidget);
            expect(find.text('店家編號 SHOP0018'), findsOneWidget);
            expect(find.text('營業中'), findsOneWidget);
            expect(find.text('店主'), findsOneWidget);
            expect(find.textContaining('服務項目 ·'), findsOneWidget);
          }
        }
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );

  testWidgets('enter callback works and employees have no edit controls', (
    tester,
  ) async {
    var entered = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: panel('sage', enter: () => entered++, edit: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('進入我的店'));
    expect(entered, 1);
    expect(find.text('店家照片與 LOGO'), findsNothing);
    expect(find.text('上傳店家照片'), findsNothing);
  });

  testWidgets('picker selection is draft until apply, cancel returns null', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? result = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showShopHomeTemplatePicker(
                  context: context,
                  selectedId: 'sage',
                  previewBuilder: (id) => panel(id),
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
    await tester.tap(find.byKey(const ValueKey('template-choice-journal')));
    await tester.pumpAndSettle();
    expect(result, 'unset');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('home-template-live-preview')),
        matching: find.byKey(const ValueKey('shop-home-template-journal')),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('apply-home-template')));
    await tester.pumpAndSettle();
    expect(result, 'journal');
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('pending and failed stats do not pretend to be zero', (
    tester,
  ) async {
    final future = Completer<Map<String, int>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: panel('sage', stats: future.future),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('—'), findsNWidgets(3));
    future.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('店務數字暫時無法讀取，請稍後重試。'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('album opens selected photo and supports previous/next', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: panel(
              'album',
              galleryUrls: const [
                'builtin-env:warm-room',
                'builtin-env:gallery-rest',
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('風景 2'));
    await tester.tap(find.text('風景 2'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gallery-photo-1')), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('上一張'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gallery-photo-0')), findsOneWidget);
    await tester.tap(find.byTooltip('下一張'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gallery-photo-1')), findsOneWidget);
    await tester.tap(find.byTooltip('關閉'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });
  testWidgets(
    'all six material templates retain working enter and photo controls',
    (tester) async {
      var enters = 0;
      var edits = 0;
      for (final id in [
        'cork',
        'linen',
        'ceramic',
        'desk_album',
        'letterpress',
        'glass',
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: panel(
                  id,
                  enter: () => enters++,
                  editMedia: () => edits++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('進入我的店'));
        await tester.tap(find.text('進入我的店'));
        await tester.ensureVisible(find.text('上傳店家照片'));
        await tester.tap(find.text('上傳店家照片'));
        final saved = ShopHouseAppearance.fromMap(
          ShopHouseAppearance(
            homeTemplateId: id,
            roofAssetId: 'preserved-roof',
          ).toMap(),
        );
        expect(saved.homeTemplateId, id);
        expect(saved.roofAssetId, 'preserved-roof');
        expect(tester.takeException(), isNull, reason: id);
      }
      expect(enters, 6);
      expect(edits, 6);
    },
  );

  testWidgets(
    'small-phone picker can reach new templates and cancel its preview',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? result = 'unset';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showShopHomeTemplatePicker(
                    context: context,
                    selectedId: 'sage',
                    previewBuilder: (id) => panel(id),
                  );
                },
                child: const Text('open-material-picker'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open-material-picker'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('template-choice-glass')),
      );
      await tester.tap(find.byKey(const ValueKey('template-choice-glass')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-template-live-preview')),
          matching: find.byKey(const ValueKey('shop-home-template-glass')),
        ),
        findsOneWidget,
      );
      expect(result, 'unset');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
