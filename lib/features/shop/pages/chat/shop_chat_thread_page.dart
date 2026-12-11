import 'package:petnest_saas/features/shop/widgets/hotel_admin_scaffold.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_style.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_global_host.dart';
// 檔案名稱：lib/features/shop/pages/chat/shop_chat_thread_page.dart
// 功能說明：全螢幕單一店家聊天頁，返回收件匣而非後台。

import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_layout.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_thread_pane.dart';

class ShopChatThreadPage extends StatelessWidget {
  const ShopChatThreadPage({
    super.key,
    required this.shopId,
    required this.threadId,
    this.initialCustomerName,
  });

  final String shopId;
  final String threadId;
  final String? initialCustomerName;

  @override
  Widget build(BuildContext context) {
    final bool compact =
        MediaQuery.sizeOf(context).width < ShopChatLayout.desktopMin;
    return Theme(
      data: ShopChatStyle.theme(Theme.of(context)),
      child: HotelAdminScaffold(
        wide: true,
        appBar: AppBar(
          toolbarHeight: 44,
          automaticallyImplyLeading: false,
          title: TextButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('返回原頁面'),
          ),
          actions: [ShopChatGlobalSession.inboxButton(context)],
        ),
        body: SafeArea(
          bottom: false,
          child: ShopChatThreadPane(
            shopId: shopId,
            threadId: threadId,
            initialCustomerName: initialCustomerName,
            compact: compact,
            onBack: null,
            onOpenFull: null,
            onMinimize: null,
          ),
        ),
      ),
    );
  }
}
