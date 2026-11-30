import 'package:flutter/material.dart';

/// Display-only hand-drawn frame: never painted into customer image files.
class DailyCareReportFrame extends StatelessWidget {
  const DailyCareReportFrame({
    super.key,
    required this.child,
    required this.fill,
    required this.ink,
    required this.radius,
    required this.padding,
    this.note = false,
  });
  final Widget child;
  final Color fill, ink;
  final double radius, padding;
  final bool note;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: ink.withValues(alpha: .05),
          blurRadius: 3,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: CustomPaint(
      foregroundPainter: _SketchFrame(ink: ink, radius: radius, note: note),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

class _SketchFrame extends CustomPainter {
  const _SketchFrame({
    required this.ink,
    required this.radius,
    required this.note,
  });
  final Color ink;
  final double radius;
  final bool note;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = ink.withValues(alpha: .30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      p,
    );
    p
      ..color = ink.withValues(alpha: .14)
      ..strokeWidth = .8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 1.5, size.width - 4, size.height - 3),
        Radius.circular(radius),
      ),
      p,
    );
    if (note) {
      final path = Path()
        ..moveTo(10, size.height - 18)
        ..quadraticBezierTo(1, size.height - 10, 1, size.height - 3)
        ..quadraticBezierTo(14, size.height - 3, 23, size.height - 12);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SketchFrame old) =>
      old.ink != ink || old.radius != radius || old.note != note;
}

class DailyCareTitleRibbon extends StatelessWidget {
  const DailyCareTitleRibbon({
    super.key,
    required this.child,
    required this.color,
  });
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _RibbonClip(),
    child: ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 5, 15, 5),
        child: child,
      ),
    ),
  );
}

class _RibbonClip extends CustomClipper<Path> {
  const _RibbonClip();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(5, 0)
    ..lineTo(s.width, 1)
    ..lineTo(s.width - 7, s.height / 2)
    ..lineTo(s.width, s.height - 1)
    ..lineTo(4, s.height)
    ..quadraticBezierTo(0, s.height / 2, 5, 0)
    ..close();
  @override
  bool shouldReclip(covariant _RibbonClip old) => false;
}

/// A live title on an open-book outline; no report text is baked into artwork.
class DailyCareOpenBook extends StatelessWidget {
  const DailyCareOpenBook({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(
    key: const ValueKey('care-storybook-open-book'),
    painter: const _OpenBookPainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 19, 12, 23),
      child: child,
    ),
  );
}

class _OpenBookPainter extends CustomPainter {
  const _OpenBookPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final outline = Path()
      ..moveTo(3, 12)
      ..quadraticBezierTo(s.width * .23, -2, s.width / 2, 10)
      ..quadraticBezierTo(s.width * .77, -2, s.width - 3, 12)
      ..lineTo(s.width - 10, s.height - 8)
      ..quadraticBezierTo(
        s.width * .75,
        s.height - 19,
        s.width / 2,
        s.height - 4,
      )
      ..quadraticBezierTo(s.width * .25, s.height - 19, 10, s.height - 8)
      ..close();
    canvas.drawPath(
      outline,
      Paint()..color = const Color(0xFFFFF8E8).withValues(alpha: .72),
    );
    canvas.drawPath(
      outline,
      Paint()
        ..color = const Color(0xFFB88961)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final crease = Path()
      ..moveTo(s.width / 2, 13)
      ..lineTo(s.width / 2, 23);
    canvas.drawPath(
      crease,
      Paint()
        ..color = const Color(0xFFD7B28E)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
    final underline = Path()
      ..moveTo(16, s.height - 17)
      ..quadraticBezierTo(
        s.width * .25,
        s.height - 24,
        s.width / 2,
        s.height - 12,
      )
      ..quadraticBezierTo(
        s.width * .75,
        s.height - 24,
        s.width - 16,
        s.height - 17,
      );
    canvas.drawPath(
      underline,
      Paint()
        ..color = const Color(0xFFE9BA70)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _OpenBookPainter oldDelegate) => false;
}

/// Layered storybook panel. The illustration deliberately crosses the paper edge.
class DailyCareStoryPanel extends StatelessWidget {
  const DailyCareStoryPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    required this.color,
    required this.ink,
    this.decoration,
  });
  final String title;
  final Widget icon, child;
  final Widget? decoration;
  final Color color, ink;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 19, bottom: 4),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        CustomPaint(
          painter: _StoryPaper(color: color, ink: ink),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 29, 9, 15),
            child: child,
          ),
        ),
        if (decoration != null)
          Positioned(
            right: -5,
            bottom: -8,
            child: IgnorePointer(
              child: Opacity(opacity: .22, child: decoration),
            ),
          ),
        Positioned(
          left: -5,
          right: -3,
          top: -16,
          child: Transform.rotate(
            angle: -.035,
            child: CustomPaint(
              painter: _BrushBand(
                color: Color.lerp(color, const Color(0xFFFFCF55), .25)!,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 7, 5, 8),
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'KleeOne',
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: ink,
                    height: 1.25,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: -10,
          top: -24,
          child: Transform.rotate(
            angle: -.14,
            child: SizedBox(width: 39, height: 39, child: icon),
          ),
        ),
      ],
    ),
  );
}

class _BrushBand extends CustomPainter {
  const _BrushBand({required this.color});
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(7, 4)
      ..quadraticBezierTo(s.width * .44, -4, s.width - 5, 3)
      ..quadraticBezierTo(s.width + 3, 6, s.width - 3, 12)
      ..lineTo(s.width - 9, s.height * .55)
      ..lineTo(s.width - 2, s.height - 3)
      ..quadraticBezierTo(s.width * .46, s.height + 2, 3, s.height - 2)
      ..quadraticBezierTo(-3, s.height * .5, 7, 4)
      ..close();
    c.drawPath(p, Paint()..color = color.withValues(alpha: .88));
    c.drawPath(
      p.shift(const Offset(1, 2)),
      Paint()
        ..color = color.withValues(alpha: .22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    c.drawLine(
      Offset(18, s.height - 5),
      Offset(s.width - 15, s.height - 6),
      Paint()
        ..color = Colors.white.withValues(alpha: .4)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _BrushBand old) => old.color != color;
}

class _StoryPaper extends CustomPainter {
  const _StoryPaper({required this.color, required this.ink});
  final Color color, ink;
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(13, 2)
      ..quadraticBezierTo(s.width * .5, -1, s.width - 12, 3)
      ..quadraticBezierTo(s.width + 2, 10, s.width - 1, 24)
      ..lineTo(s.width - 3, s.height - 17)
      ..quadraticBezierTo(s.width - 3, s.height + 2, s.width - 20, s.height - 1)
      ..quadraticBezierTo(s.width * .45, s.height - 4, 12, s.height)
      ..quadraticBezierTo(-3, s.height - 3, 1, s.height - 19)
      ..lineTo(2, 21)
      ..quadraticBezierTo(0, 5, 13, 2)
      ..close();
    c.drawPath(p, Paint()..color = color.withValues(alpha: .61));
    c.drawPath(
      p,
      Paint()
        ..color = color.withValues(alpha: .65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    c.drawPath(
      p.shift(const Offset(2, -1)),
      Paint()
        ..color = ink.withValues(alpha: .12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    c.save();
    c.clipPath(p);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(7, 23, s.width - 14, s.height - 31),
        const Radius.circular(13),
      ),
      Paint()..color = Colors.white.withValues(alpha: .48),
    );
    for (double y = 53; y < s.height - 12; y += 29) {
      c.drawLine(
        Offset(10, y),
        Offset(s.width - 10, y - 1),
        Paint()
          ..color = ink.withValues(alpha: .12)
          ..strokeWidth = .7,
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _StoryPaper old) =>
      old.color != color || old.ink != ink;
}
