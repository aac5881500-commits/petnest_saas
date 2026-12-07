import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_style.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_member_picker.dart';
// Shared backend chat surface. Never participates in the page's Row layout.
import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_chat_thread_model.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_chat_inbox_page.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_chat_thread_page.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_inbox_list.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_layout.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_mini_window.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_workspace.dart';

class ShopChatSession {
  const ShopChatSession(this.workspace, this.shopId, this.route);
  final ShopAdminWorkspaceController workspace;
  final String shopId;
  final Route<dynamic>? route;
}

class ShopChatRouteObserver extends NavigatorObserver with ChangeNotifier {
  final List<Route<dynamic>> routes = [];
  bool _scheduled = false;
  void _changed() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      notifyListeners();
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute == null) {
        routes.removeAt(index);
      } else {
        routes[index] = newRoute;
      }
    }
    _changed();
  }

  bool visible(ShopChatSession session) {
    if (!routes.contains(session.route) || routes.isEmpty) return false;
    final top = routes.last;
    return top is PageRoute &&
        !(top.settings.name ?? '').startsWith('shop-chat-');
  }
}

class ShopChatGlobalSession {
  static final current = ValueNotifier<ShopChatSession?>(null);
  static final observer = ShopChatRouteObserver();
  @visibleForTesting
  static Widget Function(String shopId)? debugInboxBuilder;
  @visibleForTesting
  static Widget Function(String id)? debugWindowBuilder;
  static void register({
    required ShopAdminWorkspaceController workspace,
    required String shopId,
    required Route<dynamic>? route,
  }) {
    final old = current.value;
    if (old?.workspace == workspace &&
        old?.shopId == shopId &&
        old?.route == route) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!workspace.isDisposed && route?.isCurrent == true) {
        current.value = ShopChatSession(workspace, shopId, route);
      }
    });
  }

  static void unregister(ShopAdminWorkspaceController workspace) {
    if (current.value?.workspace != workspace) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (current.value?.workspace == workspace) current.value = null;
    });
  }

  static Future<void> openInbox() async {
    final session = current.value;
    if (session == null ||
        session.workspace.isDisposed ||
        !session.workspace.canUseChat) {
      return;
    }
    session.workspace.closeInbox();
    if (observer.routes.any(
      (route) => route.settings.name == 'shop-chat-inbox-fullscreen',
    )) {
      observer.navigator?.popUntil(
        (route) => route.settings.name == 'shop-chat-inbox-fullscreen',
      );
      return;
    }
    await observer.navigator?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'shop-chat-inbox-fullscreen'),
        builder: (_) => _ChatAccessGate(
          session: session,
          child:
              debugInboxBuilder?.call(session.shopId) ??
              ShopChatInboxPage(shopId: session.shopId, fullScreenFlow: true),
        ),
      ),
    );
  }

  static Widget protect(Widget child) {
    final session = current.value;
    return session == null
        ? child
        : _ChatAccessGate(session: session, child: child);
  }

  static Future<void> openThread(String threadId) async {
    final session = current.value;
    if (session == null ||
        session.workspace.isDisposed ||
        !session.workspace.canUseChat) {
      return;
    }
    session.workspace.closeInbox();
    await observer.navigator?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'shop-chat-thread-fullscreen'),
        builder: (_) => _ChatAccessGate(
          session: session,
          child: ShopChatThreadPage(shopId: session.shopId, threadId: threadId),
        ),
      ),
    );
  }

  static Widget inboxButton(BuildContext context) {
    final session = current.value;
    if (session == null) return const SizedBox.shrink();
    return ValueListenableBuilder<int>(
      valueListenable: session.workspace.unreadCount,
      builder: (_, count, _) => IconButton(
        tooltip: '全部客戶訊息',
        onPressed: openInbox,
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(ShopChatService.badgeLabel(count)),
          child: const Icon(Icons.chat_bubble_outline),
        ),
      ),
    );
  }
}

class _ChatAccessGate extends StatelessWidget {
  const _ChatAccessGate({required this.session, required this.child});
  final ShopChatSession session;
  final Widget child;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session.workspace,
    builder: (_, _) =>
        !session.workspace.isDisposed && session.workspace.canUseChat
        ? child
        : Scaffold(
            appBar: AppBar(title: const Text('客戶訊息')),
            body: const Center(child: Text('店家聊天目前未啟用或沒有使用權限')),
          ),
  );
}

class ShopChatGlobalHost extends StatefulWidget {
  const ShopChatGlobalHost({super.key, required this.child});
  final Widget child;
  @override
  State<ShopChatGlobalHost> createState() => _ShopChatGlobalHostState();
}

class _ShopChatGlobalHostState extends State<ShopChatGlobalHost> {
  final _empty = ShopAdminWorkspaceController();
  OverlayEntry? _entry;
  OverlayState? _overlay;
  bool _syncScheduled = false;

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      final overlay = ShopChatGlobalSession.observer.navigator?.overlay;
      if (overlay == null) return;
      if (_overlay != overlay) {
        _entry?.remove();
        _entry?.dispose();
        _entry = OverlayEntry(builder: _buildOverlay);
        _overlay = overlay;
        overlay.insert(_entry!);
      } else {
        // Navigator routes can be pushed above this entry. Move only our entry,
        // leaving the Navigator's route entries and page state untouched.
        overlay.rearrange([_entry!], below: _entry);
        _entry!.markNeedsBuild();
      }
    });
  }

  Widget _buildOverlay(BuildContext context) {
    final session = ShopChatGlobalSession.current.value;
    if (session == null ||
        session.workspace.isDisposed ||
        !session.workspace.canUseChat) {
      return const SizedBox.shrink();
    }
    final visible = ShopChatGlobalSession.observer.visible(session);
    final mobile = ShopChatLayout.useFullScreenChat(
      MediaQuery.sizeOf(context).width,
    );
    return ShopAdminWorkspaceScope(
      controller: session.workspace,
      child: Offstage(
        offstage: !visible,
        child: Theme(
          data: ShopChatStyle.theme(Theme.of(context)),
          child: _ChatSurface(
            key: ValueKey(
              '${session.shopId}-${identityHashCode(session.workspace)}',
            ),
            session: session,
            mobile: mobile,
            active: visible,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry?.dispose();
    _empty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<ShopChatSession?>(
        valueListenable: ShopChatGlobalSession.current,
        builder: (context, session, _) {
          final workspace = session != null && !session.workspace.isDisposed
              ? session.workspace
              : _empty;
          return ShopAdminWorkspaceScope(
            controller: workspace,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                workspace,
                workspace.chat,
                ShopChatGlobalSession.observer,
              ]),
              builder: (context, _) {
                _scheduleSync();
                final visible =
                    session != null &&
                    !workspace.isDisposed &&
                    workspace.canUseChat &&
                    ShopChatGlobalSession.observer.visible(session);
                final mobile = ShopChatLayout.useFullScreenChat(
                  MediaQuery.sizeOf(context).width,
                );
                return Theme(
                  data: Theme.of(context).copyWith(
                    appBarTheme: Theme.of(context).appBarTheme.copyWith(
                      actionsPadding: visible
                          ? EdgeInsets.only(right: mobile ? 56 : 128)
                          : null,
                    ),
                  ),
                  child: widget.child,
                );
              },
            ),
          );
        },
      );
}

class _ChatSurface extends StatefulWidget {
  const _ChatSurface({
    super.key,
    required this.session,
    required this.mobile,
    required this.active,
  });
  final ShopChatSession session;
  final bool mobile;
  final bool active;
  @override
  State<_ChatSurface> createState() => _ChatSurfaceState();
}

class _ChatSurfaceState extends State<_ChatSurface> {
  Timer? _toastTimer;
  ShopChatThreadModel? _toast;
  ShopChatSession get session => widget.session;
  bool get mobile => widget.mobile;
  @override
  void initState() {
    super.initState();
    session.workspace.chat.incoming.addListener(_incoming);
  }

  void _incoming() {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() => _toast = session.workspace.chat.incoming.value);
    _toastTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    session.workspace.chat.incoming.removeListener(_incoming);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workspace = session.workspace;
    final chat = workspace.chat;
    final media = MediaQuery.of(context);
    final top = media.padding.top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final ids = chat.openIds;
        final visibleCount = ((available - 24) / 344).floor().clamp(1, 3);
        final expanded = ids
            .where((id) => !chat.minimizedIds.contains(id))
            .take(visibleCount)
            .toList();
        final collapsed = ids.where((id) => !expanded.contains(id)).toList();
        return Stack(
          children: [
            Positioned(
              top: top + 4,
              right: 4,
              width: mobile ? 48 : 120,
              height: 48,
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                child: ValueListenableBuilder<int>(
                  valueListenable: workspace.unreadCount,
                  builder: (_, count, _) => IconButton(
                    key: const Key('global-customer-message-button'),
                    tooltip: count > 0 ? '客戶訊息・$count 則未讀' : '客戶訊息',
                    icon: Badge(
                      isLabelVisible: count > 0,
                      label: Text(ShopChatService.badgeLabel(count)),
                      child: mobile
                          ? const Icon(Icons.chat_bubble_outline)
                          : const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.chat_bubble_outline, size: 20),
                                SizedBox(width: 6),
                                Text('客戶訊息', style: TextStyle(fontSize: 14)),
                              ],
                            ),
                    ),
                    onPressed: mobile
                        ? ShopChatGlobalSession.openInbox
                        : workspace.toggleInbox,
                  ),
                ),
              ),
            ),
            if (!mobile && chat.showDockWindows)
              for (var i = 0; i < expanded.length; i++)
                Positioned(
                  right: 12 + i * 344,
                  bottom: collapsed.isEmpty ? 12 : 60,
                  width: 332,
                  height: math.min(
                    440,
                    math.max(280, constraints.maxHeight - top - 90),
                  ),
                  child:
                      ShopChatGlobalSession.debugWindowBuilder?.call(
                        expanded[i],
                      ) ??
                      ShopChatMiniWindow(
                        key: chat.windowKeyFor(expanded[i]),
                        shopId: session.shopId,
                        thread:
                            chat.snapshots[expanded[i]] ??
                            ShopChatThreadModel(
                              id: expanded[i],
                              shopId: session.shopId,
                              customerUid: expanded[i],
                            ),
                        active: widget.active,
                        controller: chat,
                        highlighted: chat.highlightId == expanded[i],
                      ),
                ),
            if (!mobile &&
                ids.isNotEmpty &&
                (collapsed.isNotEmpty || !chat.showDockWindows))
              Positioned(
                right: 12,
                bottom: 8,
                width: math.min(available - 24, 1008),
                height: 44,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final id
                              in chat.showDockWindows ? collapsed : ids)
                            TextButton.icon(
                              onPressed: () => chat.restoreWindow(id),
                              icon: Badge(
                                isLabelVisible:
                                    (chat.snapshots[id]?.shopUnreadCount ?? 0) >
                                    0,
                                label: Text(
                                  ShopChatService.badgeLabel(
                                    chat.snapshots[id]?.shopUnreadCount ?? 0,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 18,
                                ),
                              ),
                              label: Text(
                                chat.snapshots[id]?.customerName.isNotEmpty ==
                                        true
                                    ? chat.snapshots[id]!.customerName
                                    : '會員',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_toast != null && !workspace.inboxOpen)
              Positioned(
                top: top + 60,
                right: 12,
                width: math.min(360, available - 24),
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    leading: const Icon(Icons.mark_chat_unread_outlined),
                    title: Text(
                      '${_toast!.customerName.isEmpty ? '會員' : _toast!.customerName}傳來新訊息',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _toast!.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      final thread = _toast!;
                      setState(() => _toast = null);
                      if (mobile) {
                        ShopChatGlobalSession.openThread(thread.id);
                      } else {
                        workspace.openThreadFromInbox(thread);
                      }
                    },
                    trailing: IconButton(
                      tooltip: '關閉提醒',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _toast = null),
                    ),
                  ),
                ),
              ),
            if (!mobile && workspace.inboxOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: workspace.closeInbox,
                  child: const ColoredBox(color: Colors.transparent),
                ),
              ),
              Positioned(
                top: top + 56,
                right: 12,
                width: 360,
                height: math.min(
                  500,
                  math.max(200, constraints.maxHeight - top - 72),
                ),
                child: Material(
                  elevation: 12,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                '客戶訊息',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                workspace.closeInbox();
                                final member = await showShopChatMemberPicker(
                                  context,
                                  session.shopId,
                                );
                                if (member != null &&
                                    !workspace.isDisposed &&
                                    workspace.canUseChat) {
                                  workspace.openThreadFromInbox(member);
                                }
                              },
                              icon: const Icon(
                                Icons.person_add_alt_1_outlined,
                                size: 18,
                              ),
                              label: const Text('找會員'),
                            ),
                            IconButton(
                              tooltip: '關閉清單',
                              onPressed: workspace.closeInbox,
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ShopChatInboxList(
                          shopId: session.shopId,
                          filter: workspace.inboxFilter,
                          query: workspace.inboxQuery,
                          onFilterChanged: workspace.setInboxFilter,
                          onQueryChanged: workspace.setInboxQuery,
                          openedThreadIds: ids.toSet(),
                          onOpenThread: (thread) {
                            workspace.openThreadFromInbox(thread);
                            workspace.closeInbox();
                          },
                        ),
                      ),
                      TextButton.icon(
                        onPressed: ShopChatGlobalSession.openInbox,
                        icon: const Icon(Icons.open_in_full, size: 16),
                        label: const Text('查看完整聊天'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
