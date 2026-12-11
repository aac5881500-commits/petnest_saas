import 'package:petnest_saas/features/shop/widgets/hotel_admin_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_chat_thread_model.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_chat_thread_page.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_global_host.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_inbox_list.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_thread_pane.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_member_picker.dart';
import 'package:petnest_saas/features/shop/widgets/chat/shop_chat_style.dart';
import 'package:petnest_saas/features/shop/widgets/shop_admin_workspace.dart';

class ShopChatInboxPage extends StatefulWidget {
  const ShopChatInboxPage({
    super.key,
    required this.shopId,
    this.fullScreenFlow = false,
    this.onConversationSelected,
    this.inboxBuilder,
  });
  final String shopId;
  final bool fullScreenFlow;
  final void Function(ShopChatThreadModel thread)? onConversationSelected;
  @visibleForTesting
  final Widget Function(ValueChanged<ShopChatThreadModel> onOpen)? inboxBuilder;
  @override
  State<ShopChatInboxPage> createState() => _ShopChatInboxPageState();
}

class _ShopChatInboxPageState extends State<ShopChatInboxPage> {
  String _filter = 'inbox', _query = '';
  ShopChatThreadModel? _selected;
  bool get _wide => MediaQuery.sizeOf(context).width >= 900;
  void _open(ShopChatThreadModel thread) {
    if (widget.onConversationSelected != null) {
      widget.onConversationSelected!(thread);
      return;
    }
    if (_wide) {
      setState(() => _selected = thread);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'shop-chat-thread-fullscreen'),
        builder: (_) => ShopChatGlobalSession.protect(
          ShopChatThreadPage(
            shopId: widget.shopId,
            threadId: thread.id,
            initialCustomerName: thread.customerName,
          ),
        ),
      ),
    );
  }

  Future<void> _findMember() async {
    final member = await showShopChatMemberPicker(context, widget.shopId);
    if (member != null && mounted) _open(member);
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ShopAdminWorkspaceScope.maybeOf(context);
    return Theme(
      data: ShopChatStyle.theme(Theme.of(context)),
      child: Builder(
        builder: (context) => HotelAdminScaffold(
          wide: true,
          backgroundColor: const Color(0xFFF1F5F1),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF5F8F4),
            surfaceTintColor: Colors.transparent,
            foregroundColor: ShopChatStyle.ink,
            title: const Text(
              '客戶訊息',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12, top: 6, bottom: 6),
                child: FilledButton.icon(
                  onPressed: _findMember,
                  icon: const Icon(Icons.add_comment_rounded, size: 17),
                  label: const Text('找會員'),
                ),
              ),
            ],
          ),
          body: ShopChatBackdrop(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) => Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1540),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        _wide ? 32 : 12,
                        _wide ? 24 : 14,
                        _wide ? 32 : 12,
                        _wide ? 28 : 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_wide)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 22),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: ShopChatStyle.accent,
                                      borderRadius: BorderRadius.circular(17),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x20397C70),
                                          blurRadius: 16,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.forum_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  const Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '訊息中心',
                                        style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w700,
                                          color: ShopChatStyle.ink,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        '讓每一次聯繫，都能輕鬆接上。',
                                        style: TextStyle(
                                          color: ShopChatStyle.muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: _wide ? 820 : double.infinity,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      _wide ? 28 : 22,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: .85,
                                      ),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x10304B42),
                                        blurRadius: 36,
                                        offset: Offset(0, 16),
                                      ),
                                    ],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: _wide ? 0 : 1,
                                        child: SizedBox(
                                          width: _wide ? 350 : null,
                                          child: ColoredBox(
                                            color: const Color(0xFFFCFDFB),
                                            child:
                                                widget.inboxBuilder?.call(
                                                  _open,
                                                ) ??
                                                ShopChatInboxList(
                                                  shopId: widget.shopId,
                                                  onFindMember: _findMember,
                                                  filter: _filter,
                                                  query: _query,
                                                  selectedThreadId:
                                                      _selected?.id,
                                                  onFilterChanged: (value) =>
                                                      setState(
                                                        () => _filter = value,
                                                      ),
                                                  onQueryChanged: (value) =>
                                                      setState(
                                                        () => _query = value,
                                                      ),
                                                  onOpenThread: _open,
                                                ),
                                          ),
                                        ),
                                      ),
                                      if (_wide) ...[
                                        const VerticalDivider(
                                          width: 1,
                                          color: Color(0xFFE8EFE9),
                                        ),
                                        Expanded(
                                          child: _selected == null
                                              ? ShopChatWelcome(
                                                  onFindMember: _findMember,
                                                )
                                              : Column(
                                                  children: [
                                                    if (workspace != null)
                                                      Container(
                                                        color: const Color(
                                                          0xFFF8FBF8,
                                                        ),
                                                        alignment: Alignment
                                                            .centerRight,
                                                        child: TextButton.icon(
                                                          onPressed: () {
                                                            workspace
                                                                .openThreadFromInbox(
                                                                  _selected!,
                                                                );
                                                            if (Navigator.of(
                                                              context,
                                                            ).canPop()) {
                                                              Navigator.of(
                                                                context,
                                                              ).pop();
                                                            }
                                                          },
                                                          icon: const Icon(
                                                            Icons
                                                                .picture_in_picture_alt,
                                                            size: 17,
                                                          ),
                                                          label: const Text(
                                                            '小視窗回覆',
                                                          ),
                                                        ),
                                                      ),
                                                    Expanded(
                                                      child: ShopChatThreadPane(
                                                        key: ValueKey(
                                                          _selected!.id,
                                                        ),
                                                        shopId: widget.shopId,
                                                        threadId: _selected!.id,
                                                        initialCustomerName:
                                                            _selected!
                                                                .customerName,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
