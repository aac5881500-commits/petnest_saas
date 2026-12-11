import 'package:petnest_saas/core/services/inspection_owner_context.dart';
import 'package:petnest_saas/features/shop/widgets/shop_dashboard_navigation.dart';
// 檔案名稱：lib/features/shop/pages/shop_contact_platform_page.dart
// 功能說明：店主查看自己的聯絡平台案件，並建立新案件後進入聊天室。

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:petnest_saas/features/shop/pages/shop_contact_request_detail_page.dart';
import 'package:petnest_saas/features/support/contact_case_labels.dart';
import 'package:petnest_saas/features/support/widgets/contact_feedback_widgets.dart';

class ShopContactPlatformPage extends StatefulWidget {
  const ShopContactPlatformPage({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopContactPlatformPage> createState() =>
      _ShopContactPlatformPageState();
}

class _ShopContactPlatformPageState extends State<ShopContactPlatformPage> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _requests;
  String _filter = 'all';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      _requests = null;
      return;
    }
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('platform_contact_requests')
        .where('userId', isEqualTo: InspectionOwnerContext.readUid(uid));
    if (InspectionOwnerContext.active) {
      query = query.where('shopId', isEqualTo: widget.shopId);
    }
    _requests = query.snapshots();
  }

  void _openCreate([String? category]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ShopContactRequestCreatePage(
          shopId: widget.shopId,
          initialCategory: category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FC),
      appBar: AppBar(
        title: const Text('聯絡平台'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonal(
              onPressed: _openCreate,
              child: const Text('建立案件'),
            ),
          ),
        ],
      ),
      body: _requests == null
          ? const _EmptyPane(title: '請先登入', message: '登入後才能查看你的案件。')
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _requests,
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
                  ) {
                    if (snapshot.hasError) {
                      return _EmptyPane(
                        title: '案件讀取失敗',
                        message: '請確認網路與權限後再試。',
                        action: '重試',
                        onPressed: () => setState(_listen),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    docs = snapshot.data!.docs.where((
                      QueryDocumentSnapshot<Map<String, dynamic>> doc,
                    ) {
                      final Map<String, dynamic> data = doc.data();
                      return (data['source'] ?? '').toString() ==
                              'shop_owner' &&
                          (data['shopId'] ?? '').toString() == widget.shopId;
                    }).toList()..sort(_newestFirst);
                    final visible = docs
                        .where(
                          (doc) =>
                              contactCategoryMatches(doc.data(), _filter) &&
                              (_statusFilter == 'all' ||
                                  (doc.data()['status'] ?? 'open') ==
                                      _statusFilter),
                        )
                        .toList();
                    return Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          children: <Widget>[
                            ContactFeedbackOverview(onCreate: _openCreate),
                            const SizedBox(height: 24),
                            Text(
                              '我的案件 · ${docs.length}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '每個主題建立一筆案件，平台回覆後可在原案件繼續補充。',
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final entry in const {
                                  'all': '全部',
                                  'open': '待處理',
                                  'processing': '處理中',
                                  'closed': '已結案',
                                }.entries)
                                  ChoiceChip(
                                    label: Text(entry.value),
                                    selected: _statusFilter == entry.key,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(
                                      () => _statusFilter = entry.key,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _filter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: '案件分類',
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              items:
                                  <String>{
                                        'all',
                                        ...shopContactCaseCategories,
                                        ...docs.map(
                                          (d) => (d.data()['category'] ?? '未分類')
                                              .toString(),
                                        ),
                                      }
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c == 'all' ? '全部分類' : c),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (value) =>
                                  setState(() => _filter = value ?? 'all'),
                            ),
                            const SizedBox(height: 12),
                            if (visible.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.forum_outlined,
                                        size: 32,
                                        color: Color(0xFF64748B),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        docs.isEmpty
                                            ? '你的意見，讓平台更好用'
                                            : '目前沒有符合條件的案件',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        '從上方選擇主題提出建議，或建立案件尋求協助。',
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 12),
                                      FilledButton(
                                        onPressed: _openCreate,
                                        child: const Text('建立案件'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ...visible.map(
                                (doc) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _CaseTile(
                                    requestId: doc.id,
                                    data: doc.data(),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
            ),
    );
  }
}

class ShopContactRequestCreatePage extends StatefulWidget {
  const ShopContactRequestCreatePage({
    super.key,
    required this.shopId,
    this.initialCategory,
  });

  final String? initialCategory;

  final String shopId;

  @override
  State<ShopContactRequestCreatePage> createState() =>
      _ShopContactRequestCreatePageState();
}

class _PendingImage {
  const _PendingImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

class _ShopContactRequestCreatePageState
    extends State<ShopContactRequestCreatePage>
    with ShopDashboardLeaveAware<ShopContactRequestCreatePage> {
  @override
  bool get dashboardHasUnsavedChanges =>
      _title.text.isNotEmpty ||
      _content.text.isNotEmpty ||
      _page.text.isNotEmpty ||
      _device != null ||
      _images.isNotEmpty;
  @override
  bool get dashboardIsBusy => _submitting;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _content = TextEditingController();
  final TextEditingController _page = TextEditingController();
  String? _device;
  String _subcategory = '';
  bool _choosing = true;
  final ImagePicker _picker = ImagePicker();
  final List<_PendingImage> _images = <_PendingImage>[];

  static const int _maxImageCount = 3;
  static const int _maxImageBytes = 5 * 1024 * 1024;

  late String _category;

  @override
  void initState() {
    super.initState();
    _category = contactFeedbackGroups.contains(widget.initialCategory)
        ? widget.initialCategory!
        : '';
  }

  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_submitting) {
      return;
    }
    final int remain = _maxImageCount - _images.length;
    if (remain <= 0) {
      _toast('最多只能上傳 3 張照片');
      return;
    }
    final List<XFile> picked = await _picker.pickMultiImage(
      imageQuality: 85,
      limit: remain,
    );
    if (picked.isEmpty || !mounted) {
      return;
    }
    final List<_PendingImage> accepted = <_PendingImage>[];
    for (final XFile image in picked) {
      final Uint8List bytes = await image.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        if (mounted) {
          _toast('${image.name} 超過 5MB，已略過');
        }
        continue;
      }
      accepted.add(_PendingImage(name: image.name, bytes: bytes));
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _images.addAll(accepted.take(remain));
    });
  }

  Future<List<String>> _upload(String requestId, String userId) async {
    final List<String> urls = <String>[];
    for (int i = 0; i < _images.length; i++) {
      final _PendingImage image = _images[i];
      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${i}_${image.name}';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('platform_contact_requests')
          .child(requestId)
          .child(fileName);
      final TaskSnapshot upload = await ref.putData(
        image.bytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: <String, String>{
            'shopId': widget.shopId,
            'userId': userId,
            'source': 'shop_owner',
          },
        ),
      );
      urls.add(await upload.ref.getDownloadURL());
    }
    return urls;
  }

  Future<void> _submit() async {
    if (_submitting ||
        _choosing ||
        _subcategory.isEmpty ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _toast('請先登入');
      return;
    }
    setState(() => _submitting = true);
    try {
      final DocumentSnapshot<Map<String, dynamic>> shopDoc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(widget.shopId)
              .get();
      final Map<String, dynamic> shop = shopDoc.data() ?? <String, dynamic>{};
      final DocumentReference<Map<String, dynamic>> docRef = FirebaseFirestore
          .instance
          .collection('platform_contact_requests')
          .doc();
      final List<String> imageUrls = await _upload(docRef.id, user.uid);
      final FieldValue now = FieldValue.serverTimestamp();
      final String title = _title.text.trim();
      final String content = _content.text.trim();
      await docRef.set(<String, dynamic>{
        'source': 'shop_owner',
        'shopId': widget.shopId,
        'shopName': (shop['name'] ?? '').toString(),
        'shopCode': (shop['shopCode'] ?? '').toString(),
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'category': _category,
        'subcategory': _subcategory,
        'pageLocation': _page.text.trim(),
        'device': _category == 'BUG 回報' ? (_device ?? '') : '',
        'title': title,
        'content': content,
        'imageUrls': imageUrls,
        'imageCount': imageUrls.length,
        'status': 'open',
        'lastMessage': content,
        'lastSenderType': 'shop_owner',
        'createdAt': now,
        'updatedAt': now,
      });
      if (!mounted) {
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ShopContactRequestDetailPage(requestId: docRef.id),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _toast('送出失敗，內容已保留');
      debugPrint('建立聯絡案件失敗：$error');
      setState(() => _submitting = false);
    }
  }

  void _stepBack() {
    if (_submitting) return;
    if (!_choosing) {
      setState(() => _choosing = true);
    } else if (_category.isNotEmpty) {
      setState(() => _category = '');
    } else {
      Navigator.maybePop(context);
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final bug = _category == 'BUG 回報';
    final layout = _category == '排版建議';
    return dashboardGuard(
      Scaffold(
        backgroundColor: const Color(0xFFFAF8FC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFAF8FC),
          leading: BackButton(onPressed: _submitting ? null : _stepBack),
          title: Text(
            _category.isEmpty
                ? '選擇聯絡主題'
                : _choosing
                ? contactGroupTitle(_category)
                : bug
                ? '回報$_subcategory問題'
                : contactGroupTitle(_category),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: _choosing
                ? ListView(
                    key: ValueKey('topics-$_category'),
                    padding: const EdgeInsets.all(18),
                    children: [
                      if (_category.isEmpty)
                        ContactFeedbackOverview(
                          onCreate: (value) =>
                              setState(() => _category = value),
                        )
                      else
                        ContactFeedbackTopics(
                          category: _category,
                          onSelected: (value) => setState(() {
                            _subcategory = value;
                            _choosing = false;
                          }),
                        ),
                    ],
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            key: const ValueKey('feedback-form'),
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                            children: [
                              const ContactFeedbackSteps(filling: true),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                margin: const EdgeInsets.only(bottom: 18),
                                decoration: BoxDecoration(
                                  color: contactTint(_category),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      contactIcon(_category),
                                      size: 20,
                                      color: contactAccent(_category),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$_category › $_subcategory',
                                        style: TextStyle(
                                          color: contactAccent(_category),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _submitting
                                          ? null
                                          : () => setState(
                                              () => _choosing = true,
                                            ),
                                      child: const Text('更換類型'),
                                    ),
                                  ],
                                ),
                              ),
                              ContactFeedbackSection(
                                number: '01',
                                title: bug
                                    ? '問題發生在哪裡？'
                                    : layout
                                    ? '想改善哪個畫面？'
                                    : '分享你的想法',
                                children: [
                                  TextFormField(
                                    key: const ValueKey('feedback-page'),
                                    controller: _page,
                                    enabled: !_submitting,
                                    maxLength: 120,
                                    decoration: InputDecoration(
                                      labelText: '頁面／位置（選填）',
                                      hintText: bug
                                          ? '例如：預約管理 → 建立訂單'
                                          : '例如：店主首頁、預約列表',
                                      counterText: '',
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    key: const ValueKey('feedback-title'),
                                    controller: _title,
                                    enabled: !_submitting,
                                    maxLength: 100,
                                    decoration: InputDecoration(
                                      labelText: bug ? '問題標題' : '主題標題',
                                      hintText: bug
                                          ? '用一句話描述遇到的問題'
                                          : '用一句話描述你的建議',
                                      counterText: '',
                                    ),
                                    validator: (value) =>
                                        (value ?? '').trim().length < 3
                                        ? '標題至少 3 個字'
                                        : null,
                                  ),
                                ],
                              ),
                              ContactFeedbackSection(
                                number: '02',
                                title: bug
                                    ? '告訴我們發生什麼事'
                                    : layout
                                    ? '你希望如何調整？'
                                    : '多說一點你的需求',
                                children: [
                                  TextFormField(
                                    key: const ValueKey('feedback-content'),
                                    controller: _content,
                                    enabled: !_submitting,
                                    minLines: 5,
                                    maxLines: 10,
                                    maxLength: 3000,
                                    decoration: InputDecoration(
                                      labelText: bug ? '操作步驟與異常情況' : '詳細說明',
                                      alignLabelWithHint: true,
                                      hintText: contactCategoryHint(_category),
                                    ),
                                    validator: (value) =>
                                        (value ?? '').trim().length < 10
                                        ? '內容至少 10 個字'
                                        : null,
                                  ),
                                  if (bug) ...[
                                    const SizedBox(height: 16),
                                    DropdownButtonFormField<String>(
                                      key: const ValueKey('feedback-device'),
                                      initialValue: _device,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: '使用裝置',
                                        hintText: '選擇發生問題時的裝置',
                                      ),
                                      items: const ['手機', '平板', '電腦', '其他／不確定']
                                          .map(
                                            (d) => DropdownMenuItem(
                                              value: d,
                                              child: Text(d),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: _submitting
                                          ? null
                                          : (value) =>
                                                setState(() => _device = value),
                                      validator: (value) =>
                                          value == null ? '請選擇使用裝置' : null,
                                    ),
                                  ],
                                ],
                              ),
                              ContactFeedbackSection(
                                number: '03',
                                title: bug ? '補充問題畫面' : '補充參考畫面',
                                children: [
                                  _AttachmentBox(
                                    images: _images,
                                    submitting: _submitting,
                                    onPick: _pickImages,
                                    onRemove: (index) {
                                      if (!_submitting) {
                                        setState(() => _images.removeAt(index));
                                      }
                                    },
                                  ),
                                ],
                              ),
                              ContactFeedbackGuidance(category: _category),
                            ],
                          ),
                        ),
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF7153AB),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: _submitting ? null : _submit,
                                icon: Icon(
                                  _submitting
                                      ? Icons.hourglass_top_rounded
                                      : Icons.send_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _submitting
                                      ? '送出中…'
                                      : bug
                                      ? '送出 BUG 回報'
                                      : '送出${contactGroupTitle(_category)}',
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
    );
  }
}

class _AttachmentBox extends StatelessWidget {
  const _AttachmentBox({
    required this.images,
    required this.submitting,
    required this.onPick,
    required this.onRemove,
  });

  final List<_PendingImage> images;
  final bool submitting;
  final VoidCallback onPick;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('附件 ${images.length}/3　每張最多 5MB'),
            if (images.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List<Widget>.generate(images.length, (int index) {
                  return Stack(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          images[index].bytes,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: InkWell(
                          onTap: () => onRemove(index),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: submitting || images.length >= 3 ? null : onPick,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('新增截圖／參考圖片'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseTile extends StatelessWidget {
  const _CaseTile({required this.requestId, required this.data});

  final String requestId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final String status = (data['status'] ?? 'open').toString();
    final String title = (data['title'] ?? '未填標題').toString();
    final String category = contactCaseCategoryLabel(data);
    final String when = _timeText(data['updatedAt'] ?? data['createdAt']);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  ShopContactRequestDetailPage(requestId: requestId),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusLabel(status: status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$category　$when',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 4),
              Text(
                contactCaseSummary(data),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF334155)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      'processing' => (const Color(0xFF1D4ED8), const Color(0xFFEFF6FF)),
      'closed' => (const Color(0xFF475569), const Color(0xFFF1F5F9)),
      _ => (const Color(0xFFB45309), const Color(0xFFFFF7ED)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        contactCaseStatusLabel(status),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane({
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.forum_outlined,
              size: 36,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: 12),
              FilledButton(onPressed: onPressed, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}

int _newestFirst(
  QueryDocumentSnapshot<Map<String, dynamic>> a,
  QueryDocumentSnapshot<Map<String, dynamic>> b,
) {
  final int left = _millis(a.data()['updatedAt'] ?? a.data()['createdAt']);
  final int right = _millis(b.data()['updatedAt'] ?? b.data()['createdAt']);
  return right.compareTo(left);
}

String _timeText(Object? value) {
  final DateTime? time = _date(value);
  if (time == null) {
    return '-';
  }
  return '${contactDayLabel(time)} ${contactClockLabel(time)}';
}

DateTime? _date(Object? value) {
  if (value is Timestamp) {
    return value.toDate().toLocal();
  }
  return null;
}

int _millis(Object? value) {
  return _date(value)?.millisecondsSinceEpoch ?? 0;
}
