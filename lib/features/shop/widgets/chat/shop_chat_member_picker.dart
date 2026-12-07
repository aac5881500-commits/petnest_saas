import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_chat_thread_model.dart';
import 'package:petnest_saas/core/services/member_list_query_service.dart';
import 'package:petnest_saas/core/services/shop_chat_service.dart';

class ShopChatMemberTarget {
  static bool canMessage(Map<String, dynamic> data) =>
      ShopChatService.canStartWithMember(data);
  static ShopChatThreadModel fromMember(
    String shopId,
    String id,
    Map<String, dynamic> data,
  ) => ShopChatThreadModel(
    id: id,
    shopId: shopId,
    customerUid: id,
    customerName: (data['name'] ?? '會員').toString(),
    customerPhone: (data['phone'] ?? '').toString(),
    customerPhotoUrl: (data['photoUrl'] ?? data['avatarUrl'] ?? '').toString(),
  );
}

Future<ShopChatThreadModel?> showShopChatMemberPicker(
  BuildContext context,
  String shopId,
) => showDialog<ShopChatThreadModel>(
  context: context,
  builder: (_) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: SizedBox(
      width: 480,
      height: 600,
      child: ShopChatMemberPicker(shopId: shopId),
    ),
  ),
);

class ShopChatMemberPicker extends StatefulWidget {
  const ShopChatMemberPicker({super.key, required this.shopId});
  final String shopId;
  @override
  State<ShopChatMemberPicker> createState() => _ShopChatMemberPickerState();
}

class _ShopChatMemberPickerState extends State<ShopChatMemberPicker> {
  final search = TextEditingController();
  Timer? timer;
  int generation = 0;
  bool loading = false, hasMore = false;
  String? error;
  QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> members = [];
  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    timer?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    final request = ++generation;
    setState(() {
      loading = true;
      error = null;
      if (reset) {
        members.clear();
        cursor = null;
      }
    });
    try {
      var nextCursor = cursor;
      while (true) {
        final page = await MemberListQueryService.instance.loadPage(
          shopId: widget.shopId,
          filter: 'app',
          keyword: search.text,
          cursor: nextCursor,
        );
        if (!mounted || request != generation) return;
        final eligible = page.docs
            .where((doc) => ShopChatMemberTarget.canMessage(doc.data()))
            .toList();
        if (eligible.isNotEmpty || !page.hasMore || page.cursor == nextCursor) {
          setState(() {
            members.addAll(eligible);
            cursor = page.cursor;
            hasMore = page.hasMore;
            loading = false;
          });
          break;
        }
        // Skip pages containing only unlinked/ineligible members instead of
        // showing an empty result while later pages still have account members.
        nextCursor = page.cursor;
      }
    } catch (_) {
      if (mounted && request == generation) {
        setState(() {
          error = '會員暫時載入失敗，請再試一次';
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                '找會員，聊一下',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: '關閉會員搜尋',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '只列出已連結帳號的店內會員，選好就能聊天。',
            style: TextStyle(fontSize: 12, color: Color(0xFF68738D)),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: search,
          autofocus: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: '搜尋姓名或電話',
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: (_) {
            generation++;
            setState(() {
              members.clear();
              loading = true;
              error = null;
            });
            timer?.cancel();
            timer = Timer(
              const Duration(milliseconds: 320),
              () => _load(reset: true),
            );
          },
        ),
      ),
      Expanded(
        child: error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error!),
                    TextButton(
                      onPressed: () => _load(reset: true),
                      child: const Text('重試'),
                    ),
                  ],
                ),
              )
            : members.isEmpty && loading
            ? const Center(child: CircularProgressIndicator())
            : members.isEmpty
            ? const Center(child: Text('沒有找到符合的會員，換個名字或電話試試'))
            : ListView(
                children: [
                  for (final doc in members)
                    Builder(
                      builder: (context) {
                        final data = doc.data();
                        final name = (data['name'] ?? '會員').toString();
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              name.isEmpty ? '會' : name.characters.first,
                            ),
                          ),
                          title: Text(name),
                          subtitle: Text((data['phone'] ?? '').toString()),
                          trailing: const Icon(Icons.chat_bubble_outline),
                          onTap: () => Navigator.pop(
                            context,
                            ShopChatMemberTarget.fromMember(
                              widget.shopId,
                              doc.id,
                              data,
                            ),
                          ),
                        );
                      },
                    ),
                  if (hasMore)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextButton(
                        onPressed: loading ? null : () => _load(),
                        child: Text(loading ? '載入中…' : '載入更多會員'),
                      ),
                    ),
                ],
              ),
      ),
    ],
  );
}
