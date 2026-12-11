import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:petnest_saas/core/services/member_identity.dart';
import 'package:petnest_saas/core/services/inspection_owner_context.dart';
import 'package:petnest_saas/features/auth/pages/login_page.dart';
import 'package:petnest_saas/features/support/contact_case_labels.dart';
import 'package:petnest_saas/features/support/widgets/contact_case_chat.dart';
import 'package:petnest_saas/features/support/widgets/contact_feedback_widgets.dart';
import 'package:petnest_saas/features/shop/pages/chat/shop_customer_chat_page.dart';
import '../widgets/member_support_links.dart';

const memberContactCategories = ['帳號協助', '異常回報', '隱私與安全', '意見建議'];

class MemberContactPlatformPage extends StatelessWidget {
  const MemberContactPlatformPage({super.key, this.shopId = ''});
  final String shopId;
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    initialData: FirebaseAuth.instance.currentUser,
    builder: (context, auth) {
      final user = auth.data;
      if (!isRegisteredMember(user)) {
        return Scaffold(
          appBar: AppBar(title: const Text('聯絡平台')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.support_agent,
                    size: 60,
                    color: Color(0xFF8061A8),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '登入後聯絡平台',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '為了保留案件與回覆紀錄，請先登入會員。',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => LoginPage(redirectShopId: shopId),
                      ),
                    ),
                    child: const Text('登入／註冊'),
                  ),
                  TextButton(
                    onPressed: () => openCustomerPlatformHome(context),
                    child: const Text('回平台首頁'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return _MemberCases(
        key: ValueKey(user!.uid),
        userId: user.uid,
        shopId: shopId,
      );
    },
  );
}

class _MemberCases extends StatefulWidget {
  const _MemberCases({super.key, required this.userId, required this.shopId});
  final String userId, shopId;
  @override
  State<_MemberCases> createState() => _MemberCasesState();
}

class _MemberCasesState extends State<_MemberCases> {
  late final _cases = FirebaseFirestore.instance
      .collection('platform_contact_requests')
      .where('userId', isEqualTo: widget.userId)
      .where('source', isEqualTo: 'member')
      .snapshots();
  void _create(String category) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) =>
          MemberContactCreatePage(shopId: widget.shopId, category: category),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF8FC),
    appBar: AppBar(
      title: const Text('聯絡平台'),
      actions: [
        IconButton(
          tooltip: '回平台首頁',
          onPressed: () => openCustomerPlatformHome(context),
          icon: const Icon(Icons.home_outlined),
        ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              '有什麼需要我們協助？',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF59466D),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '平台問題交給我們；預約、入住、照護與退款進度，請聯絡原店家。',
              style: TextStyle(color: Color(0xFF887B94), height: 1.6),
            ),
            if (widget.shopId.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ShopCustomerChatPage(shopId: widget.shopId),
                    ),
                  ),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('訂單與入住問題 → 聯絡此店家'),
                ),
              ),
            const SizedBox(height: 14),
            MemberContactCategoryCards(onSelected: _create),
            const SizedBox(height: 26),
            const Text(
              '我的平台案件',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _cases,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('案件讀取失敗，請確認網路連線後再試。');
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs =
                    snapshot.data!.docs
                        .where((d) => d.data()['source'] == 'member')
                        .toList()
                      ..sort((a, b) {
                        final left = a.data()['updatedAt'];
                        final right = b.data()['updatedAt'];
                        return (right is Timestamp
                                ? right.millisecondsSinceEpoch
                                : 0)
                            .compareTo(
                              left is Timestamp
                                  ? left.millisecondsSinceEpoch
                                  : 0,
                            );
                      });
                if (docs.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Text(
                        '還沒有案件。從上方選擇主題，我們會在這裡回覆你。',
                        style: TextStyle(height: 1.6),
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final doc in docs)
                      Card(
                        child: ListTile(
                          title: Text((doc.data()['title'] ?? '').toString()),
                          subtitle: Text(
                            '${doc.data()['category']} · ${contactCaseStatusLabel((doc.data()['status'] ?? 'open').toString())}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ContactCaseChat(
                                requestId: doc.id,
                                viewer: ContactCaseViewer.member,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class MemberContactCategoryCards extends StatelessWidget {
  const MemberContactCategoryCards({super.key, required this.onSelected});
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, category) in memberContactCategories.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: [
              const Color(0xFFE8F1FF),
              const Color(0xFFFFEAE3),
              const Color(0xFFF0E8FC),
              const Color(0xFFE6F4EB),
            ][i],
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: ValueKey('member-contact-$category'),
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                [
                  Icons.manage_accounts_outlined,
                  Icons.bug_report_outlined,
                  Icons.shield_outlined,
                  Icons.lightbulb_outline,
                ][i],
                color: const Color(0xFF655174),
              ),
              title: Text(
                category,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                [
                  '登入、帳號與會員使用問題',
                  '按鈕沒反應、頁面錯誤或操作異常',
                  '個人資料、隱私與安全疑慮',
                  '分享你希望改善的平台體驗',
                ][i],
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onSelected(category),
            ),
          ),
        ),
    ],
  );
}

class MemberContactCreatePage extends StatefulWidget {
  const MemberContactCreatePage({
    super.key,
    required this.shopId,
    required this.category,
  });
  final String shopId, category;
  @override
  State<MemberContactCreatePage> createState() =>
      _MemberContactCreatePageState();
}

class _MemberContactCreatePageState extends State<MemberContactCreatePage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(), _content = TextEditingController();
  final _images = <Uint8List>[];
  bool _busy = false;
  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  void _toast(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));
  Future<void> _pick() async {
    try {
      final picked = await ImagePicker().pickMultiImage(
        limit: 3 - _images.length,
        imageQuality: 85,
      );
      for (final file in picked.take(3 - _images.length)) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        if (bytes.length > 5 * 1024 * 1024) {
          _toast('每張圖片最多 5MB');
          continue;
        }
        setState(() => _images.add(bytes));
      }
    } catch (_) {
      if (mounted) _toast('無法選取圖片，請稍後再試');
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        InspectionOwnerContext.active ||
        !_form.currentState!.validate()) {
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (!isRegisteredMember(user)) {
      _toast('請先登入會員');
      return;
    }
    setState(() => _busy = true);
    final ref = FirebaseFirestore.instance
        .collection('platform_contact_requests')
        .doc();
    bool created = false;
    try {
      final now = FieldValue.serverTimestamp();
      await ref.set(<String, dynamic>{
        'source': 'member',
        'userId': user!.uid,
        'userName': user.displayName ?? '',
        'userEmail': user.email ?? '',
        'shopId': widget.shopId,
        'category': widget.category,
        'title': _title.text.trim(),
        'content': _content.text.trim(),
        'status': 'open',
        'imageUrls': <String>[],
        'imageCount': 0,
        'lastMessage': _content.text.trim(),
        'lastSenderType': 'member',
        'createdAt': now,
        'updatedAt': now,
      });
      created = true;
      final urls = <String>[];
      for (var i = 0; i < _images.length; i++) {
        final upload = FirebaseStorage.instance.ref(
          'platform_contact_requests/${ref.id}/${user.uid}_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
        );
        await upload.putData(
          _images[i],
          SettableMetadata(contentType: 'image/jpeg'),
        );
        urls.add(await upload.getDownloadURL());
        await ref.update({
          'imageUrls': List<String>.of(urls),
          'imageCount': urls.length,
        });
      }
    } catch (error) {
      if (!mounted) return;
      if (!created) {
        setState(() => _busy = false);
        _toast('送出失敗，內容已保留，請稍後再試');
        return;
      }
      _toast('案件已送出，但附件未全部完成，請在案件中聯絡平台補充。');
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ContactCaseChat(
          requestId: ref.id,
          viewer: ContactCaseViewer.member,
        ),
      ),
    );
  }

  Future<bool> _leave() async {
    if (_busy) return false;
    if (_title.text.isEmpty && _content.text.isEmpty && _images.isEmpty) {
      return true;
    }
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('離開尚未送出的案件？'),
            content: const Text('離開後，這次填寫的內容與圖片不會保留。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('繼續填寫'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('離開'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:
        !_busy &&
        _title.text.isEmpty &&
        _content.text.isEmpty &&
        _images.isEmpty,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop) return;
      final navigator = Navigator.of(context);
      if (await _leave() && mounted) navigator.pop();
    },
    child: Scaffold(
      backgroundColor: const Color(0xFFFAF8FC),
      appBar: AppBar(title: Text(widget.category)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  '訂單更改、入住、照護與退款進度，請聯絡店家；這裡由平台協助處理平台問題。',
                  style: TextStyle(color: Color(0xFF887B94), height: 1.6),
                ),
                const SizedBox(height: 18),
                ContactFeedbackSection(
                  number: '01',
                  title: '告訴我們需要什麼協助',
                  children: [
                    TextFormField(
                      key: const ValueKey('member-contact-title'),
                      controller: _title,
                      enabled: !_busy,
                      maxLength: 100,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: '標題'),
                      validator: (v) =>
                          (v ?? '').trim().length < 3 ? '標題至少 3 個字' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const ValueKey('member-contact-content'),
                      controller: _content,
                      enabled: !_busy,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 3000,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: '詳細說明',
                        alignLabelWithHint: true,
                        hintText: widget.category == '異常回報'
                            ? '請說明發生頁面、操作步驟、預期結果與實際情況'
                            : '請描述你需要協助的事項，請勿提供密碼或完整信用卡資訊',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().length < 10 ? '內容至少 10 個字' : null,
                    ),
                  ],
                ),
                ContactFeedbackSection(
                  number: '02',
                  title: '補充截圖（選填）',
                  children: [
                    Text('已選 ${_images.length}/3 張，每張最多 5MB'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (i, bytes) in _images.indexed)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.memory(
                                bytes,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() => _images.removeAt(i)),
                                child: const Text('移除'),
                              ),
                            ],
                          ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy || _images.length >= 3 ? null : _pick,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('新增截圖'),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(_busy ? '送出中…' : '送出給平台'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
