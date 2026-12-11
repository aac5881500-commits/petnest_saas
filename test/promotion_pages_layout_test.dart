import 'dart:io';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart' show FieldPath;
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:cloud_firestore_platform_interface/src/pigeon/messages.pigeon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/discount_campaign_model.dart';
import 'package:petnest_saas/core/models/coupon_template_model.dart';
import 'package:petnest_saas/core/models/member_coupon_model.dart';
import 'package:petnest_saas/core/models/special_date_surcharge_model.dart';
import 'package:petnest_saas/features/shop/pages/shop_discount_campaign_form_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_discount_setting_page.dart';
import 'package:petnest_saas/features/shop/pages/shop_special_date_surcharge_form_page.dart';
import 'package:petnest_saas/features/admin/pages/admin_coupon_template_form_page.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_copy_suggestion.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_editor_layout.dart';
import 'package:petnest_saas/features/shop/widgets/discount_campaign_type_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_PromotionCoreMock());
  setUpAll(() async {
    await Firebase.initializeApp();
    await (FontLoader(
      'PromotionPreview',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const prefix =
        'dev.flutter.pigeon.cloud_firestore_platform_interface.FirebaseFirestoreHostApi.';
    final metadata = InternalSnapshotMetadata(
      hasPendingWrites: false,
      isFromCache: true,
    );
    var sequence = 0;
    void events(String kind, String id, Object snapshot) {
      final channel = 'plugins.flutter.io/firebase_firestore/$kind/$id';
      const codec = StandardMethodCodec(_PromotionFirestoreCodec());
      messenger.setMockMethodCallHandler(MethodChannel(channel, codec), (
        call,
      ) async {
        if (call.method == 'listen') {
          Future.microtask(() {
            // Test-only native event delivery. No Firebase connection is created.
            // ignore: deprecated_member_use
            messenger.handlePlatformMessage(
              channel,
              codec.encodeSuccessEnvelope(snapshot),
              (_) {},
            );
          });
        }
        return null;
      });
    }

    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        '${prefix}documentReferenceSnapshot',
        _PromotionFirestoreCodec(),
      ),
      (args) async {
        final id = 'promotion-test-${sequence++}';
        final request = (args! as List)[1] as DocumentReferenceRequest;
        events(
          'document',
          id,
          InternalDocumentSnapshot(
            path: request.path,
            data: {'enabled': true},
            metadata: metadata,
          ),
        );
        return [id];
      },
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        '${prefix}querySnapshot',
        _PromotionFirestoreCodec(),
      ),
      (args) async {
        final id = 'promotion-query-${sequence++}';
        final path = (args! as List)[1] as String;
        final docs = <InternalDocumentSnapshot>[
          if (path.endsWith('discount_campaigns'))
            InternalDocumentSnapshot(
              path: '$path/sample',
              metadata: metadata,
              data: {
                'name': '長住 5 晚享 9 折',
                'type': 'longStay',
                'valueType': 'percent',
                'applyTarget': 'room',
                'discountValue': 10,
                'minimumNights': 5,
                'enabled': true,
              },
            ),
        ];
        events(
          'query',
          id,
          InternalQuerySnapshot(
            documents: docs,
            documentChanges: [],
            metadata: metadata,
          ),
        );
        return [id];
      },
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        '${prefix}queryGet',
        _PromotionFirestoreCodec(),
      ),
      (_) async => [
        InternalQuerySnapshot(
          documents: [],
          documentChanges: [],
          metadata: metadata,
        ),
      ],
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        '${prefix}documentReferenceGet',
        _PromotionFirestoreCodec(),
      ),
      (args) async {
        final request = (args! as List)[1] as DocumentReferenceRequest;
        return [
          InternalDocumentSnapshot(
            path: request.path,
            data: {},
            metadata: metadata,
          ),
        ];
      },
    );
  });
  final now = DateTime(2026, 12, 8);
  Widget page(String kind) => switch (kind) {
    'campaign' => ShopDiscountCampaignFormPage(
      shopId: 'offline-layout',
      campaignType: DiscountCampaignType.longStay,
      campaign: DiscountCampaignModel(
        id: 'sample',
        shopId: 'offline-layout',
        name: '長住 5 晚享 9 折',
        type: DiscountCampaignType.longStay,
        valueType: DiscountValueType.percent,
        applyTarget: DiscountApplyTarget.room,
        discountValue: 10,
        minimumNights: 5,
        enabled: true,
        createdAt: now,
        updatedAt: now,
      ),
    ),
    'surcharge' => ShopSpecialDateSurchargeFormPage(
      shopId: 'offline-layout',
      surcharge: SpecialDateSurchargeModel(
        id: 'sample',
        shopId: 'offline-layout',
        name: '連假加價',
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 25),
        amountPerNight: 300,
        enabled: true,
        createdAt: now,
        updatedAt: now,
      ),
    ),
    _ => AdminCouponTemplateFormPage(
      shopId: 'offline-layout',
      template: CouponTemplateModel(
        id: 'sample',
        shopId: 'offline-layout',
        name: '住宿 300 元折價券',
        type: MemberCouponType.fixedAmount,
        applyTarget: MemberCouponApplyTarget.room,
        discountValue: 300,
        minimumAmount: 1000,
        enabled: true,
        createdAt: now,
        updatedAt: now,
      ),
    ),
  };
  for (final width in [390.0, 1200.0]) {
    for (final kind in ['campaign', 'surcharge', 'coupon']) {
      testWidgets(
        '$kind actual form keeps conditions before optional copy at $width',
        (t) async {
          t.view.physicalSize = Size(width, 1000);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final key = GlobalKey();
          await t.pumpWidget(
            RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                  fontFamily: 'PromotionPreview',
                  colorScheme: ColorScheme.fromSeed(seedColor: promotionAccent),
                ),
                home: page(kind),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(find.byType(PromotionSaveBar), findsOneWidget);
          expect(find.byType(PromotionCopySuggestion), findsOneWidget);
          expect(t.takeException(), isNull);
          final dir = Platform.environment['PROMOTION_LAYOUT_CAPTURE_DIR'];
          Future<void> snap(String suffix) async {
            if (dir == null) return;
            await t.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: 1.5);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory(dir).create(recursive: true);
              await File(
                '$dir/promotion-$kind-${width.toInt()}$suffix.png',
              ).writeAsBytes(data!.buffer.asUint8List());
              image.dispose();
            });
          }

          await snap('');
          await Scrollable.ensureVisible(
            t.element(find.byType(PromotionCopySuggestion)),
            alignment: .15,
          );
          await t.pumpAndSettle();
          expect(find.text('套用說明').hitTestable(), findsOneWidget);
          expect(t.takeException(), isNull);
          await snap('-copy');
          await t.pumpWidget(const SizedBox());
          await t.pumpAndSettle();
        },
      );
    }
  }
  for (final width in [390.0, 1440.0]) {
    testWidgets('discount hub opens its management flow at $width', (t) async {
      t.view.physicalSize = Size(width, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: 'PromotionPreview',
              colorScheme: ColorScheme.fromSeed(seedColor: promotionAccent),
            ),
            home: const ShopDiscountSettingPage(shopId: 'offline-layout'),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('新增優惠活動'), findsWidgets);
      expect(t.takeException(), isNull);
      final dir = Platform.environment['PROMOTION_LAYOUT_CAPTURE_DIR'];
      if (dir != null) {
        await t.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.5);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$dir/promotion-hub-${width.toInt()}.png',
          ).writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      if (width < 980) {
        final activeCampaign = find.widgetWithText(ListTile, '長住 5 晚享 9 折');
        expect(activeCampaign.hitTestable(), findsOneWidget);
        await t.tap(activeCampaign);
        await t.pumpAndSettle();
        final editor = find.byType(ShopDiscountCampaignFormPage);
        expect(
          t.widget<ShopDiscountCampaignFormPage>(editor).campaign?.id,
          'sample',
        );
        Navigator.of(t.element(editor)).pop();
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('自動優惠活動'));
        await t.tap(find.text('自動優惠活動'));
        await t.pumpAndSettle();
        expect(find.text('目前生效的價格與優惠'), findsOneWidget);
      } else {
        await t.tap(find.text('查看完整條件').hitTestable().first);
        await t.pumpAndSettle();
        expect(find.text('可與優惠券併用：否').hitTestable(), findsOneWidget);
        await t.tap(find.widgetWithText(FilledButton, '新增優惠活動'));
        await t.pumpAndSettle();
        expect(find.text('選擇優惠類型'), findsOneWidget);
        await t.tap(
          find.descendant(
            of: find.byType(DiscountCampaignTypePickerPage),
            matching: find.text('長住優惠'),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('設定優惠條件'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    });
  }
}

class _PromotionCoreMock extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async => [
    CoreInitializeResponse(
      name: '[DEFAULT]',
      options: CoreFirebaseOptions(
        apiKey: '123',
        projectId: '123',
        appId: '123',
        messagingSenderId: '123',
        storageBucket: 'promotion-layout.invalid',
      ),
      pluginConstants: {},
    ),
  ];
}

// FieldPath is native-bound in the production codec; decode it for the test host.
class _PromotionFirestoreCodec extends PigeonCodec {
  const _PromotionFirestoreCodec();
  @override
  Object? readValueOfType(int type, ReadBuffer buffer) {
    if (type == 192) {
      final length = readSize(buffer);
      return FieldPath([
        for (var i = 0; i < length; i++) readValue(buffer)! as String,
      ]);
    }
    return super.readValueOfType(type, buffer);
  }
}
