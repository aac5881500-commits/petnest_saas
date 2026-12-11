import 'package:flutter/material.dart';
import 'package:petnest_saas/features/shop/widgets/promotion_editor_layout.dart';

/// Suggestions never change the draft until the owner explicitly applies one.
class PromotionCopySuggestion extends StatelessWidget {
  const PromotionCopySuggestion({
    super.key,
    required this.name,
    required this.description,
    required this.nameController,
    required this.descriptionController,
    this.enabled = true,
    this.onApplied,
  });

  final String name;
  final String description;
  final TextEditingController nameController;
  final TextEditingController descriptionController;
  final bool enabled;
  final VoidCallback? onApplied;

  Future<void> _apply(
    BuildContext context,
    TextEditingController controller,
    String suggestion,
    String label,
  ) async {
    if (controller.text == suggestion) return;
    if (controller.text.trim().isNotEmpty) {
      final bool? replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('套用建議$label？'),
          scrollable: true,
          content: Text('目前的$label將替換為：\n$suggestion'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('保留原文'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('替換'),
            ),
          ],
        ),
      );
      if (replace != true || !context.mounted) return;
    }
    controller.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
    onApplied?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bool ready = name.isNotEmpty && description.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E4F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: promotionAccent,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '依設定提供建議',
                  style: TextStyle(
                    color: promotionAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '自由選用，套用後仍可修改；調整條件後請重新檢查文案。',
            style: TextStyle(
              color: Color(0xFF6B7588),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          if (!ready)
            const Text(
              '完成優惠條件後，這裡會出現建議名稱與說明。',
              style: TextStyle(color: Color(0xFF596579), height: 1.5),
            )
          else ...[
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                color: promotionInk,
                fontWeight: FontWeight.w800,
                height: 1.5,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                onPressed: enabled
                    ? () => _apply(context, nameController, name, '名稱')
                    : null,
                label: const Text('套用名稱'),
              ),
            ),
            const Divider(height: 12, color: Color(0xFFDCE1F0)),
            Text(
              description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF596579),
                height: 1.6,
                fontSize: 13,
              ),
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.notes_rounded, size: 18),
                  onPressed: enabled
                      ? () => _apply(
                          context,
                          descriptionController,
                          description,
                          '說明',
                        )
                      : null,
                  label: const Text('套用說明'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('建議說明'),
                      scrollable: true,
                      content: SelectableText(description),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('關閉'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('查看完整說明'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
