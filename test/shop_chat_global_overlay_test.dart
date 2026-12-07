import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/shop_menu_button.dart';
import 'package:petnest_saas/features/shop/widgets/shop_frontend_preview_frame.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petnest_saas/core/models/shop_chat_thread_model.dart';
import 'package:petnest_saas/core/models/home_shortcut_gate.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_workspace.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_global_host.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_composer.dart';

ShopChatThreadModel thread(String id, {int unread = 1, int minute = 1}) =>
    ShopChatThreadModel(
      id: id,
      shopId: 's',
      customerUid: id,
      customerName: '客戶$id',
      lastMessage: '訊息$minute',
      lastMessageAt: DateTime(2026, 12, 4, 12, minute),
      lastSenderType: 'customer',
      shopUnreadCount: unread,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('只有啟用且明確選擇 PetNest 店家聊天才可用', () {
    for (final enabled in [false, true]) {
      for (final type in ['', 'line', 'phone', 'petnest_chat']) {
        expect(
          ShopChatService.isEnabled({
            'storeChatEnabled': true,
            'floatingContactButton': {'enabled': enabled, 'type': type},
          }),
          enabled && type == 'petnest_chat',
        );
      }
    }
    expect(ShopChatService.isEnabled(null), isFalse);
    expect(ShopChatService.isEnabled({'storeChatEnabled': true}), isFalse);
    expect(
      ShopChatService.resolvedFloatingType({
        'storeChatEnabled': true,
        'floatingContactButton': {'enabled': true},
      }),
      isEmpty,
    );
    expect(
      HomeShortcutGate.fromShop(
        {
          'storeChatEnabled': true,
          'floatingContactButton': {'enabled': false, 'type': 'petnest_chat'},
        },
        memberCenterEnabled: true,
        showShopMenus: true,
      ).chatProvisioned,
      isFalse,
    );
  });

  late ShopAdminWorkspaceController workspace;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    workspace = ShopAdminWorkspaceController(canUseChat: true);
    ShopChatGlobalSession.debugWindowBuilder = (id) => Material(
      key: ValueKey('window-$id'),
      child: Column(
        children: [
          Text('客戶$id'),
          TextField(
            key: ValueKey('input-$id'),
            controller: workspace.chat.inputOf(id),
          ),
          TextButton(
            onPressed: () => workspace.chat.minimizeWindow(id),
            child: Text('縮小$id'),
          ),
        ],
      ),
    );
    ShopChatGlobalSession.debugInboxBuilder = (_) => Scaffold(
      appBar: AppBar(title: const Text('完整客戶訊息')),
      body: const Text('所有聯絡的客戶'),
    );
  });
  tearDown(() {
    ShopChatGlobalSession.current.value = null;
    ShopChatGlobalSession.debugWindowBuilder = null;
    ShopChatGlobalSession.debugInboxBuilder = null;
    workspace.dispose();
  });

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(1440, 900),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [ShopChatGlobalSession.observer],
        builder: (_, child) => ShopChatGlobalHost(child: child!),
        home: Builder(
          builder: (context) {
            ShopChatGlobalSession.register(
              workspace: workspace,
              shopId: 's',
              route: ModalRoute.of(context),
            );
            return Scaffold(
              appBar: AppBar(title: const Text('後台首頁')),
              body: SizedBox.expand(
                key: const Key('work-area'),
                child: Column(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (previewContext) => Scaffold(
                            body: ShopFrontendPreviewFrame(
                              shopId: 's',
                              shopCode: 'demo',
                              showExpand: false,
                              scaleToFit: true,
                              onClose: () =>
                                  Navigator.of(previewContext).maybePop(),
                              previewBodyOverride: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ShopMenuButton(
                                    shopId: 's',
                                    userId: 'staff',
                                    shopName: '測試旅店',
                                    logoUrl: '',
                                    theme: HomeThemeModel.modernDefault,
                                    surface:
                                        FrontendNavigationConfig.surfaceOpaque,
                                    bottomBarHeight: 64,
                                    visible: true,
                                    persistPosition: false,
                                    allowNavigation: false,
                                    onPlatform: () => fail('預覽選單不可返回平台'),
                                    onAdmin: () => fail('應關閉原預覽頁'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: const Text('開前台預覽'),
                    ),
                    TextField(key: const Key('order-draft')),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('全畫面訂單')),
                            body: const SizedBox.expand(key: Key('order-area')),
                          ),
                        ),
                      ),
                      child: const Text('開訂單'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('320px 前台預覽可從左上及左下返回，聊天不遮住預覽工具', (tester) async {
    await mount(tester, size: const Size(320, 800));
    Future<void> openPreview() async {
      await tester.tap(find.text('開前台預覽'));
      await tester.pumpAndSettle();
    }

    await openPreview();
    final tools = find.byTooltip('預覽工具');
    final chat = find.byIcon(Icons.chat_bubble_outline);
    expect(chat, findsOneWidget);
    expect(
      tester.getRect(tools).right,
      lessThanOrEqualTo(tester.getRect(chat).left),
    );
    await tester.tap(tools);
    await tester.pumpAndSettle();
    expect(find.text('重新整理'), findsOneWidget);
    await tester.tap(find.text('重新整理'));
    await tester.pumpAndSettle();

    await tester.tap(chat);
    await tester.pumpAndSettle();
    expect(find.text('完整客戶訊息'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('回後台'));
    await tester.pumpAndSettle();
    expect(find.text('後台首頁'), findsOneWidget);
    await openPreview();
    await tester.tap(find.byTooltip('店家選單'));
    await tester.pumpAndSettle();
    expect(find.text('返回平台'), findsNothing);
    await tester.tap(find.text('回店家後台'));
    await tester.pumpAndSettle();
    expect(find.text('後台首頁'), findsOneWidget);
  });

  testWidgets('跨全畫面子頁仍有入口，兩窗不壓縮工作頁並保留各自草稿', (tester) async {
    await mount(tester);
    final original = tester.getSize(find.byKey(const Key('work-area')));
    await tester.enterText(find.byKey(const Key('order-draft')), '訂單未儲存');
    workspace.chat.openFromInbox(thread('a'));
    workspace.chat.openFromInbox(thread('b'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('work-area'))), original);
    expect(find.byKey(const ValueKey('window-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('window-b')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('input-a')), '給a');
    await tester.enterText(find.byKey(const ValueKey('input-b')), '給b');
    await tester.tap(find.text('開訂單'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byKey(const Key('order-area'))).width,
      original.width,
    );
    expect(workspace.chat.inputOf('a').text, '給a');
    expect(workspace.chat.inputOf('b').text, '給b');
    workspace.chat.minimizeWindow('a');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('window-a')), findsNothing);
    expect(find.byKey(const ValueKey('window-b')), findsOneWidget);
    workspace.chat.restoreWindow('a');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('window-a')), findsOneWidget);
    expect(workspace.chat.inputOf('a').text, '給a');
    ShopChatGlobalSession.observer.navigator!.pop();
    await tester.pumpAndSettle();
    expect(find.text('訂單未儲存'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('手機不顯示小視窗，入口進全頁並可返回原工作頁', (tester) async {
    await mount(tester, size: const Size(390, 844));
    workspace.chat.openFromInbox(thread('a'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('window-a')), findsNothing);
    await tester.enterText(find.byKey(const Key('order-draft')), '手機工作草稿');
    await tester.tap(find.byKey(const Key('global-customer-message-button')));
    await tester.pumpAndSettle();
    expect(find.text('完整客戶訊息'), findsOneWidget);
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsNothing,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('手機工作草稿'), findsOneWidget);
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('聊天停用後入口與已開視窗消失，工作頁保留', (tester) async {
    await mount(tester);
    workspace.chat.openFromInbox(thread('a'));
    await tester.pumpAndSettle();
    workspace.revokeChat();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('window-a')), findsNothing);
    expect(find.byKey(const Key('work-area')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('新訊提醒可關閉，未讀仍保留；不會自動開啟或替換視窗', (tester) async {
    await mount(tester);
    workspace.chat.ingestInbox([thread('a')]);
    await tester.pump();
    expect(find.text('客戶a傳來新訊息'), findsNothing);
    workspace.unreadCount.value = 2;
    workspace.chat.ingestInbox([thread('a', unread: 2, minute: 2)]);
    await tester.pump();
    expect(find.text('客戶a傳來新訊息'), findsOneWidget);
    expect(workspace.chat.openIds, isEmpty);
    await tester.tap(find.byTooltip('關閉提醒'));
    await tester.pump();
    expect(find.text('客戶a傳來新訊息'), findsNothing);
    expect(workspace.unreadCount.value, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('對話框開啟時不遮住彈窗，離開後台後不殘留入口', (tester) async {
    await mount(tester);
    workspace.chat.openFromInbox(thread('a'));
    await tester.pumpAndSettle();
    final navigator = ShopChatGlobalSession.observer.navigator!;
    showDialog<void>(
      context: navigator.context,
      builder: (context) => AlertDialog(
        title: const Text('原本的操作確認'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉確認'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsNothing,
    );
    expect(find.text('原本的操作確認'), findsOneWidget);
    await tester.tap(find.text('關閉確認'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('window-a')), findsOneWidget);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('已離開後台')),
      ),
      (_) => false,
    );
    await tester.pumpAndSettle();
    expect(find.text('已離開後台'), findsOneWidget);
    expect(
      find.byKey(const Key('global-customer-message-button')),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('輸入列在 $width 寬可操作，中文選字不誤送', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final input = TextEditingController();
      var sent = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ShopChatComposer(
                controller: input,
                enabled: true,
                sending: false,
                onSendText: () => sent++,
                onPickImage: () {},
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      input.value = const TextEditingValue(
        text: '貓咪',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(sent, 0);
      input.value = const TextEditingValue(
        text: '貓咪',
        selection: TextSelection.collapsed(offset: 2),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(sent, width < 1100 ? 0 : 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      input.dispose();
    });
  }

  test('載入最近80筆摘要不會關閉較早對話或丟掉草稿', () {
    workspace.chat.openFromInbox(thread('old'));
    workspace.chat.inputOf('old').text = '舊客草稿';
    workspace.chat.ingestInbox([for (var i = 0; i < 80; i++) thread('$i')]);
    expect(workspace.chat.openIds, contains('old'));
    expect(workspace.chat.inputOf('old').text, '舊客草稿');
  });
}
