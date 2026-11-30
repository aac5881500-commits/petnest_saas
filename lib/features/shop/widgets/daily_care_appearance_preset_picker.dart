import 'package:flutter/material.dart';
import '../../../core/models/daily_care_appearance_preset.dart';
import '../../../core/models/daily_care_setting_model.dart';
import 'daily_care_full_journal_preview.dart';

class DailyCareAppearancePresetPicker extends StatelessWidget {
  const DailyCareAppearancePresetPicker({
    super.key,
    required this.setting,
    required this.onPreview,
    required this.onApply,
    this.enabled = true,
    this.selectedId = '',
  });
  final DailyCareSettingModel setting;
  final ValueChanged<DailyCareAppearancePreset> onPreview, onApply;
  final bool enabled;
  final String selectedId;
  Widget _thumbnail(DailyCareAppearancePreset preset) => Padding(
    padding: const EdgeInsets.all(12),
    child: SizedBox(
      height: 370,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AbsorbPointer(
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 430,
              height: 1320,
              child: DailyCareFullJournalPreview(
                setting: preset.apply(setting),
                isDaycare: false,
                sessionLabels: const [],
                sessionIndex: 0,
                canvasOnly: true,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= 1050
          ? 3
          : c.maxWidth >= 620
          ? 2
          : 1;
      final width = (c.maxWidth - (columns - 1) * 18) / columns;
      return Wrap(
        spacing: 18,
        runSpacing: 18,
        children: [
          for (final preset in dailyCareAppearancePresets.where(
            (p) => p.template.isNotEmpty,
          ))
            SizedBox(
              width: width,
              child: Card(
                key: ValueKey('daily-care-preset-${preset.id}'),
                margin: EdgeInsets.zero,
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: selectedId == preset.id
                        ? preset.tint
                        : const Color(0xFFE5DED3),
                    width: selectedId == preset.id ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: enabled ? () => onPreview(preset) : null,
                      child: _thumbnail(preset),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            preset.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            preset.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6C6B65),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              TextButton(
                                key: ValueKey(
                                  'preview-daily-care-preset-${preset.id}',
                                ),
                                onPressed: enabled
                                    ? () => onPreview(preset)
                                    : null,
                                child: Text(
                                  selectedId == preset.id ? '正在預覽' : '同頁預覽',
                                ),
                              ),
                              FilledButton.tonal(
                                key: ValueKey(
                                  'apply-daily-care-preset-${preset.id}',
                                ),
                                onPressed: enabled
                                    ? () => onApply(preset)
                                    : null,
                                child: const Text('套用此模板'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
