import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_inbox_list.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_chat_inbox_page.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_member_picker.dart';
import 'package:petnest_saas/core/models/shop_chat_message_model.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_message_list.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final file = File('C:/Windows/Fonts/msjh.ttc');
    if (file.existsSync()) {
      final loader = FontLoader('PreviewJhengHei')
        ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      await loader.load();
    }
    final icons = File(
      'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await loader.load();
    }
  });
  test('可私訊對象只用自己的店家會員ID；手動、封存與合併會員不發起', () {
    expect(ShopChatMemberTarget.canMessage({'source': 'app'}), isTrue);
    expect(ShopChatMemberTarget.canMessage({'source': 'admin'}), isFalse);
    expect(ShopChatMemberTarget.canMessage({'isArchived': true}), isFalse);
    expect(
      ShopChatMemberTarget.canMessage({'mergedToUserId': 'other'}),
      isFalse,
    );
    final target = ShopChatMemberTarget.fromMember(
      'my-shop',
      'actual-member-id',
      {'name': '王小美', 'phone': '0912345678'},
    );
    expect(target.shopId, 'my-shop');
    expect(target.id, 'actual-member-id');
    expect(target.customerUid, 'actual-member-id');
    expect(target.lastMessage, isEmpty);
  });
  for (final shopViewer in [true, false]) {
    testWidgets('店家／客戶視角 $shopViewer 訊息方向保持正確', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShopChatMessageList(
              viewerIsShop: shopViewer,
              shopName: '旅店',
              primaryColor: Colors.indigo,
              messages: const [
                ShopChatMessageModel(
                  id: 'a',
                  shopId: 's',
                  threadId: 't',
                  senderUid: 'customer',
                  senderType: 'customer',
                  text: '客戶提問',
                ),
                ShopChatMessageModel(
                  id: 'b',
                  shopId: 's',
                  threadId: 't',
                  senderUid: 'shop',
                  senderType: 'shop',
                  text: '店家回覆',
                ),
              ],
            ),
          ),
        ),
      );
      final customerX = tester.getCenter(find.text('客戶提問')).dx;
      final shopX = tester.getCenter(find.text('店家回覆')).dx;
      expect(shopViewer ? shopX > customerX : customerX > shopX, isTrue);
    });
  }
  for (final width in [1440.0, 390.0, 320.0]) {
    testWidgets('真實聊天頁 $width 無示範入口且版面可用', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(useMaterial3: true, fontFamily: 'PreviewJhengHei'),
            home: ShopChatInboxPage(
              shopId: 'test-shop',
              inboxBuilder: (onOpen) => ShopChatInboxList(
                shopId: 'test-shop',
                onOpenThread: onOpen,
                onFindMember: () {},
                shopStream: Stream.value({
                  'floatingContactButton': {
                    'enabled': true,
                    'type': 'petnest_chat',
                  },
                }),
                threadsStream: Stream.value(const []),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('示範'), findsNothing);
      expect(find.text('找會員'), findsOneWidget);
      expect(find.text('最近'), findsOneWidget);
      expect(find.text('目前沒有對話'), findsOneWidget);
      expect(tester.takeException(), isNull);
      const output = String.fromEnvironment('CHAT_PREVIEW_OUTPUT');
      if (output.isNotEmpty && width != 320) {
        final render =
            boundary.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await render.toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$output/chat-real-style-${width.toInt()}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
