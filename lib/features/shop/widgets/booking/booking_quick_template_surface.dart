import 'booking_cream_header.dart';
import 'booking_editorial_design.dart';
import 'package:flutter/material.dart';

/// 兩款參考圖的可操作介面骨架；圖像僅負責插畫，文字與控制項保留原生。
class BookingQuickTemplateSurface extends StatelessWidget {
  const BookingQuickTemplateSurface({
    super.key,
    required this.style,
    required this.shopName,
    required this.pets,
    required this.dates,
    required this.reminder,
    required this.campaign,
  });
  final String style, shopName;
  final Widget pets, dates, reminder, campaign;
  static const heroAsset = 'assets/images/booking_cream_hero_v1.png';
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cream = style == 'cream';
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cream) ...[
          const BookingCreamHeader(step: 1),
        ] else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: CustomPaint(
              painter: _RoofPainter(colors),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 22),
                child: Column(
                  children: [
                    _brand(colors),
                    const SizedBox(height: 18),
                    Text(
                      '預約資料',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        const SizedBox(height: 12),
        pets,
        const SizedBox(height: 20),
        dates,
        const SizedBox(height: 18),
        Container(
          padding: EdgeInsets.all(cream ? 10 : 4),
          decoration: BoxDecoration(
            color: cream ? BookingEditorial.tint(context) : colors.surface,
            borderRadius: BorderRadius.circular(cream ? 28 : 18),
            border: cream ? null : Border.all(color: colors.outline),
          ),
          child: reminder,
        ),
        campaign,
        const SizedBox(height: 18),
        if (!cream)
          Row(
            children: [
              Text(
                '1/3',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: i == 0 ? colors.primary : colors.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
    return DefaultTextStyle.merge(
      style: TextStyle(
        fontFamily: cream
            ? BookingEditorial.body(14, context).fontFamily
            : null,
        color: cream
            ? BookingEditorial.theme(context).textColor
            : colors.onSurface,
      ),
      child: content,
    );
  }

  Widget _brand(ColorScheme colors) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PetNest',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              shopName,
              style: const TextStyle(fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      Icon(Icons.home_outlined, size: 44, color: colors.secondary),
    ],
  );
}

class _RoofPainter extends CustomPainter {
  const _RoofPainter(this.colors);
  final ColorScheme colors;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.primaryContainer,
    );
    final roof = Path()
      ..moveTo(0, size.height * .5)
      ..quadraticBezierTo(
        size.width * .2,
        size.height * .31,
        size.width * .5,
        14,
      )
      ..quadraticBezierTo(
        size.width * .8,
        size.height * .31,
        size.width,
        size.height * .5,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(roof, Paint()..color = colors.surface);
  }

  @override
  bool shouldRepaint(covariant _RoofPainter oldDelegate) =>
      colors != oldDelegate.colors;
}
