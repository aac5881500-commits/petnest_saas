import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';

class BookingServiceOption {
  const BookingServiceOption({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String imageUrl;
  final IconData fallbackIcon;
  final VoidCallback onTap;
}

/// Shared by the accommodation/daycare chooser and the full service catalogue.
class BookingServiceOptions extends StatelessWidget {
  const BookingServiceOptions({
    super.key,
    required this.theme,
    required this.options,
  });

  final HomeThemeModel theme;
  final List<BookingServiceOption> options;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.backgroundColor,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        constraints.maxWidth >= 980 && options.length > 2
                        ? 3
                        : constraints.maxWidth >= 620
                        ? 2
                        : 1;
                    const gap = 12.0;
                    final width =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    return SizedBox(
                      width: constraints.maxWidth,
                      child: Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final option in options)
                            SizedBox(width: width, child: _serviceTile(option)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceTile(BookingServiceOption option) {
    final placeholder = ColoredBox(
      color: Color.alphaBlend(
        theme.primaryColor.withValues(alpha: 0.10),
        theme.cardColor,
      ),
      child: Icon(option.fallbackIcon, size: 25, color: theme.primaryColor),
    );
    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.cardBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: option.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(
                  dimension: 52,
                  child: option.imageUrl.trim().isEmpty
                      ? placeholder
                      : Image.network(
                          option.imageUrl,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => placeholder,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: theme.textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      option.subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: theme.textColor.withValues(alpha: 0.76),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 21,
                color: theme.textColor.withValues(alpha: 0.56),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
