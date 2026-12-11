import 'package:flutter/material.dart';
import 'booking_arrival_preview.dart';
import 'package:petnest_saas/core/models/booking_page_appearance.dart';

class BookingQuickTemplateCard extends StatelessWidget {
  const BookingQuickTemplateCard({
    super.key,
    required this.style,
    required this.selected,
    required this.onApply,
    this.compact = false,
  });
  final String style;
  final bool selected, compact;
  final VoidCallback? onApply;
  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outlineVariant,
        width: selected ? 2 : 1,
      ),
    ),
    child: InkWell(
      onTap: onApply,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: compact ? 64 : 94,
                child: style == 'editorial'
                    ? Image.asset(
                        BookingPageAppearance.defaultHero,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : style == 'cream'
                    ? Image.asset(
                        'assets/images/booking_cream_hero_v1.png',
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : style == 'house'
                    ? Container(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        padding: const EdgeInsets.all(8),
                        child: Center(
                          child: Container(
                            width: 120,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(34),
                                bottom: Radius.circular(6),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.home_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 22,
                                ),
                                SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.pets,
                                      size: 13,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.secondary,
                                    ),
                                    SizedBox(width: 18),
                                    Icon(
                                      Icons.pets,
                                      size: 13,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.secondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.fill,
                        child: SizedBox(
                          width: 180,
                          child: BookingLayoutThumbnail(style: style),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    style == 'original'
                        ? '原始預設'
                        : BookingPageAppearance.styles[style]!,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 14 : 15,
                    ),
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle,
                    color: Theme.of(context).colorScheme.primary,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                BookingPageAppearance.descriptions[style]!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonal(
              onPressed: onApply,
              child: Text(selected ? '已選用' : '選用模板', maxLines: 1),
            ),
          ],
        ),
      ),
    ),
  );
}
