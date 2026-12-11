import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';

/// Naturally sized, detachable service tile for tenant-specific member features.
class MemberLifestyleTile extends StatelessWidget {
  const MemberLifestyleTile({
    super.key,
    required this.width,
    required this.theme,
    required this.tint,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.attribution,
  });
  final Widget? attribution;
  final double width;
  final HomeThemeModel theme;
  final Color tint;
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final narrow = width < 240;
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Icon(icon, size: 22, color: theme.textColor),
      ),
    );
    final arrow = Icon(
      Icons.chevron_right_rounded,
      size: 20,
      color: theme.textColor.withValues(alpha: 0.55),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            color: theme.textColor,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            style: TextStyle(
              color: theme.textColor.withValues(alpha: 0.78),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ?attribution,
      ],
    );
    return SizedBox(
      width: width,
      child: Material(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.cardBorderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: narrow
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          180 * MediaQuery.textScalerOf(context).scale(1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [badge, const Spacer(), arrow]),
                        const SizedBox(height: 10),
                        details,
                      ],
                    ),
                  )
                : Row(
                    children: [
                      badge,
                      const SizedBox(width: 12),
                      Expanded(child: details),
                      const SizedBox(width: 4),
                      arrow,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
