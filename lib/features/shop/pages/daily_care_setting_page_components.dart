part of 'daily_care_setting_page.dart';

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.dimmed = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: 5),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 14),
          ],
          Opacity(opacity: dimmed ? 0.48 : 1, child: child),
        ],
      ),
    );
  }
}

class _EnableSwitch extends StatelessWidget {
  const _EnableSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.switchKey,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key switchKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        Switch(key: switchKey, value: value, onChanged: onChanged),
      ],
    );
  }
}

class _ReportModeOption {
  const _ReportModeOption({
    required this.value,
    required this.title,
    required this.subtitle,
  });

  final String value;
  final String title;
  final String subtitle;
}

class _ReportModeCard extends StatelessWidget {
  const _ReportModeCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ReportModeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const Color brand = Color(0xFF3D6F9F);
    return Material(
      color: selected ? const Color(0xFFE7F0F8) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? brand : const Color(0xFFE5E7EB),
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                option.title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? brand : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                option.subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CareFieldOption {
  const _CareFieldOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.inputType,
    this.fixed = false,
  });

  final String key;
  final String label;
  final IconData icon;
  final String inputType;
  final bool fixed;
}
