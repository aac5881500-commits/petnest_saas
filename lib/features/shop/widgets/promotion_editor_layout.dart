import 'package:flutter/material.dart';

import 'hotel_admin_scaffold.dart';

const promotionCanvas = HotelAdminStyle.canvas;
const promotionInk = HotelAdminStyle.ink;
const promotionAccent = HotelAdminStyle.accent;

/// Uses the editor's available width, including when embedded beside a list.
class PromotionEditorLayout extends StatelessWidget {
  const PromotionEditorLayout({
    super.key,
    required this.children,
    this.header,
    this.preview,
  });
  final List<Widget> children;
  final Widget? header;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool split = constraints.maxWidth >= 920 && preview != null;
        final double gutter = constraints.maxWidth < 600 ? 16 : 24;
        final List<Widget> fields = [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            children[i],
          ],
        ];
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: split
                ? Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 24),
                    child: Column(
                      children: [
                        if (header != null) ...[
                          header!,
                          const SizedBox(height: 20),
                        ],
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  key: const ValueKey(
                                    'promotion-editor-fields',
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: fields,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              SizedBox(
                                width: 300,
                                child: SingleChildScrollView(
                                  key: const ValueKey(
                                    'promotion-editor-preview',
                                  ),
                                  child: preview,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    key: const ValueKey('promotion-editor-fields'),
                    padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (header != null) ...[
                          header!,
                          const SizedBox(height: 16),
                        ],
                        ...fields,
                        if (preview != null) ...[
                          const SizedBox(height: 16),
                          preview!,
                        ],
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class PromotionSaveBar extends StatelessWidget {
  const PromotionSaveBar({
    super.key,
    required this.summary,
    required this.label,
    required this.onSave,
    this.saving = false,
    this.onCancel,
  });
  final String summary;
  final String label;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: HotelAdminStyle.line)),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final Widget summaryText = Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF52625A),
                      fontSize: 12,
                      height: 1.45,
                    ),
                  );
                  final Widget save = FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: promotionAccent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: saving ? null : onSave,
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded, size: 20),
                    label: Text(saving ? '儲存中…' : label),
                  );
                  if (constraints.maxWidth < 600) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [summaryText, const SizedBox(height: 8), save],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: summaryText),
                      const SizedBox(width: 20),
                      if (onCancel != null) ...[
                        TextButton(
                          onPressed: saving ? null : onCancel,
                          child: const Text('取消'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      SizedBox(width: 200, child: save),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PromotionSectionHeading extends StatelessWidget {
  const PromotionSectionHeading({
    super.key,
    required this.number,
    required this.title,
    required this.subtitle,
  });
  final String number;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: promotionAccent.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: promotionAccent,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: promotionInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF52625A),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class PromotionManagementRow extends StatelessWidget {
  const PromotionManagementRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.badge,
    required this.onTap,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final MaterialColor color;
  final String title;
  final String description;
  final String badge;
  final VoidCallback onTap;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color.shade700, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: promotionInk,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF52625A),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          badge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Color(0xFF67786E),
                  ),
                ],
              ),
            ),
          ),
          if (actionLabel != null || secondaryActionLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (secondaryActionLabel != null && onSecondaryAction != null)
                    OutlinedButton(
                      onPressed: onSecondaryAction,
                      child: Text(secondaryActionLabel!),
                    ),
                  if (actionLabel != null && onAction != null)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: promotionAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Keeps errors actionable when saving a long form from its fixed action bar.
bool validatePromotionForm(GlobalKey<FormState> formKey) {
  final FormState? form = formKey.currentState;
  if (form == null) return false;
  final Set<FormFieldState<Object?>> invalid = form.validateGranularly();
  if (invalid.isEmpty) return true;
  final BuildContext target = invalid.first.context;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (target.mounted) {
      Scrollable.ensureVisible(
        target,
        alignment: .2,
        duration: const Duration(milliseconds: 250),
      );
    }
  });
  return false;
}
