import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_global_host.dart';
// 檔案名稱：lib/features/shop/widgets/chat/shop_chat_entry.dart
// 功能說明：後台聊天入口：窄螢幕 Navigator.push 全頁收件匣，寬螢幕才開桌機 Dock。

import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_chat_inbox_page.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_layout.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_workspace.dart';

class ShopChatEntry {
  ShopChatEntry._();

  static const String inboxRouteName = 'shop-chat-inbox-fullscreen';

  @visibleForTesting
  static Widget Function(String shopId)? debugFullScreenInboxBuilder;

  static ShopChatSurface surfaceOf(BuildContext context) {
    return ShopChatLayout.surfaceForWidth(MediaQuery.sizeOf(context).width);
  }

  static Future<void> open(
    BuildContext context, {
    required String shopId,
    bool toggleDesktop = true,
  }) {
    final workspace = ShopAdminWorkspaceScope.maybeOf(context);
    if (workspace != null && !workspace.canUseChat) return Future<void>.value();
    if (surfaceOf(context) == ShopChatSurface.fullScreenInbox) {
      if (ShopChatGlobalSession.current.value != null) {
        return ShopChatGlobalSession.openInbox();
      }
      return Navigator.of(context, rootNavigator: true).push<void>(
        storefrontPageRoute<void>(
          context,
          settings: const RouteSettings(name: inboxRouteName),
          builder: (_) =>
              debugFullScreenInboxBuilder?.call(shopId) ??
              ShopChatInboxPage(shopId: shopId, fullScreenFlow: true),
        ),
      );
    }
    if (toggleDesktop) {
      workspace?.toggleInbox();
    } else {
      workspace?.openInbox();
    }
    return Future<void>.value();
  }
}
