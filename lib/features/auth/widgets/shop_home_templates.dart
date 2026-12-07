import 'package:flutter/material.dart';
import 'shop_home_template_catalog.dart';
import 'shop_home_template_view.dart';
import 'shop_home_template_header.dart';
export 'shop_home_template_catalog.dart';
export 'shop_home_template_view.dart';
export 'shop_home_template_header.dart';

Future<String?> showShopHomeTemplatePicker({
  required BuildContext context,
  required String selectedId,
  required Widget Function(String id) previewBuilder,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _TemplatePicker(selectedId: selectedId, previewBuilder: previewBuilder),
);

class _TemplatePicker extends StatefulWidget {
  const _TemplatePicker({
    required this.selectedId,
    required this.previewBuilder,
  });
  final String selectedId;
  final Widget Function(String) previewBuilder;
  @override
  State<_TemplatePicker> createState() => _TemplatePickerState();
}

class _TemplatePickerState extends State<_TemplatePicker> {
  late String selected = widget.selectedId;
  bool? _desktopPreview;
  @override
  Widget build(BuildContext context) {
    final desktopPreview =
        _desktopPreview ?? (MediaQuery.sizeOf(context).width >= 850);
    final chosen = ShopHomeTemplate.find(selected);
    final choices = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final item in [null, ...ShopHomeTemplate.all])
          SizedBox(
            width: 148,
            child: Material(
              color: item?.background ?? Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: ValueKey('template-choice-${item?.id ?? 'original'}'),
                onTap: () => setState(() => selected = item?.id ?? ''),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      width: selected == (item?.id ?? '') ? 2 : 1,
                      color: selected == (item?.id ?? '')
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey.withValues(alpha: .25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TemplateThumbnail(template: item),
                      const SizedBox(height: 8),
                      Text(
                        item?.name ?? '原有外觀',
                        style: TextStyle(
                          color: item?.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      if (selected == (item?.id ?? ''))
                        Text(
                          '已選取',
                          style: TextStyle(color: item?.accent, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(chosen?.description ?? '保留原本的小屋或簡約外觀與素材設定'),
        const SizedBox(height: 12),
        Row(
          children: [
            ChoiceChip(
              label: const Text('桌機'),
              selected: desktopPreview,
              onSelected: (_) => setState(() => _desktopPreview = true),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('手機'),
              selected: !desktopPreview,
              onSelected: (_) => setState(() => _desktopPreview = false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRect(
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: desktopPreview ? 1100 : 390,
              child: IgnorePointer(
                key: const ValueKey('home-template-live-preview'),
                child: chosen == null
                    ? widget.previewBuilder(selected)
                    : ShopHomePreviewFrame(
                        template: chosen,
                        child: widget.previewBuilder(selected),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 1120,
        height: MediaQuery.sizeOf(context).height * .9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '挑一個喜歡的首頁',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '關閉',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('照片、LOGO 和店家資料都會保留。使用你的店家資料預覽，可切換桌機／手機。'),
              ),
            ),
            const Divider(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 850) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 510,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: choices,
                          ),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: preview,
                          ),
                        ),
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('左右滑動挑選風格'),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: choices,
                        ),
                        const SizedBox(height: 24),
                        preview,
                      ],
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    key: const ValueKey('apply-home-template'),
                    onPressed: () => Navigator.pop(context, selected),
                    child: const Text('套用模板'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateThumbnail extends StatelessWidget {
  const _TemplateThumbnail({this.template});
  final ShopHomeTemplate? template;
  @override
  Widget build(BuildContext context) {
    if (template == null) {
      return const SizedBox(
        height: 92,
        child: Center(child: Icon(Icons.cottage_outlined, size: 34)),
      );
    }
    return SizedBox(
      height: 92,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 1050,
            child: IgnorePointer(
              child: ShopHomeTemplateView(
                template: template!,
                shopName: '我的店家',
                shopId: 'SHOP',
                shopCode: '',
                location: '店裡的日常',
                coverUrl: 'builtin-env:warm-shop',
                logoUrl: '',
                isPublic: true,
                isOpenNow: true,
                role: '店主',
                serviceText: '貓咪旅館',
                hours: '10:00–20:00',
                onEnter: () {},
                onEditMedia: () {},
                canEdit: false,
                statsFuture: Future.value({
                  'pendingOrders': 0,
                  'transferUploadedOrders': 4,
                  'memberCount': 4,
                }),
                galleryUrls: const [
                  'builtin-env:warm-room',
                  'builtin-env:gallery-rest',
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
