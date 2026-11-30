import 'package:flutter/material.dart';
import '../models/daily_care_setting_model.dart';

/// Platform-provided decoration only; all photos and text remain live data.
class DailyCareTemplateBanner extends StatelessWidget {
  const DailyCareTemplateBanner({
    super.key,
    required this.setting,
    required this.petNames,
  });
  final DailyCareSettingModel setting;
  final String petNames;
  @override
  Widget build(BuildContext context) {
    final style = setting.journalTemplate;
    final ink = Color(
      setting.journalHeader.inkColorArgb == 0
          ? 0xFF594534
          : setting.journalHeader.inkColorArgb,
    );
    final asset = switch (style) {
      'storybook' || 'bento' => 'storybook',
      'forest' => 'forest',
      'letter' => 'letter',
      _ => '',
    };
    final title = petNames == '尚未指定寵物' || petNames.isEmpty
        ? '照護日記'
        : '$petNames的照護日記';
    return Container(
      key: ValueKey('care-template-banner-$style'),
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: style == 'magazine'
            ? const Color(0xFF302C27)
            : const Color(0xFFFFFBF3),
        borderRadius: BorderRadius.circular(style == 'magazine' ? 2 : 18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (asset.isNotEmpty)
            Image.asset(
              'assets/images/care_${asset}_header_v1.png',
              height: 128,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  style == 'magazine' ? 'DAILY CARE JOURNAL' : '每一份日常，都被好好照顧',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    color: style == 'magazine' ? const Color(0xFFD9C18D) : ink,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: style == 'magazine' ? 27 : 23,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                    color: style == 'magazine' ? Colors.white : ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DailyCareTemplateSection extends StatelessWidget {
  const DailyCareTemplateSection({
    super.key,
    required this.style,
    required this.index,
    required this.child,
  });
  final String style;
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (style == 'letter') {
      return Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFD9D8D2))),
        ),
        child: child,
      );
    }
    if (style == 'forest') {
      return Container(
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0xFF8A946F), width: 3)),
        ),
        padding: const EdgeInsets.only(left: 8),
        child: child,
      );
    }
    return child;
  }
}
