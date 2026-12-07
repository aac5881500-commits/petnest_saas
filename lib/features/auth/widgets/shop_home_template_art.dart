import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Transparent illustrations generated from the approved reference boards.
class HomeTemplateArt extends StatelessWidget {
  const HomeTemplateArt(this.kind, {super.key, this.width = 100, this.height});
  final String kind;
  final double width;
  final double? height;
  static String path(String kind) => 'assets/images/my_shop_${kind}_v2.png';
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Image.asset(
        path(kind),
        width: width,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}

/// Texture, tape and paper edges stay native so they remain crisp at any size.
class HomePaper extends StatelessWidget {
  const HomePaper({
    super.key,
    required this.child,
    required this.color,
    this.ruled = false,
    this.punched = false,
  });
  final Widget child;
  final Color color;
  final bool ruled, punched;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PaperPainter(color, ruled: ruled, punched: punched),
    child: child,
  );
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.color, {required this.ruled, required this.punched});
  final Color color;
  final bool ruled, punched;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, 3);
    for (double x = 0; x <= size.width; x += 7) {
      path.lineTo(x, 2 + math.sin(x * 1.8) * 1.4);
    }
    path.lineTo(size.width, size.height - 3);
    for (double x = size.width; x >= 0; x -= 7) {
      path.lineTo(x, size.height - 2 + math.sin(x * 1.5) * 1.2);
    }
    path.close();
    canvas.drawShadow(
      path,
      const Color(0xFF715539).withValues(alpha: .18),
      3,
      false,
    );
    canvas.drawPath(path, Paint()..color = color);
    final random = math.Random(14);
    final grain = Paint()
      ..color = const Color(0xFF83664B).withValues(alpha: .045);
    final count = (size.width * size.height / 85).clamp(0, 12000).toInt();
    for (var i = 0; i < count; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + random.nextDouble() * 1.4, y + .4),
        grain..strokeWidth = .4,
      );
    }
    if (ruled) {
      final line = Paint()
        ..color = const Color(0xFFAA8566).withValues(alpha: .2)
        ..strokeWidth = .6;
      for (double y = 58; y < size.height - 12; y += 43) {
        canvas.drawLine(Offset(24, y), Offset(size.width - 20, y), line);
      }
      canvas.drawLine(
        const Offset(37, 14),
        Offset(37, size.height - 12),
        Paint()..color = const Color(0xFFCA8D7C).withValues(alpha: .25),
      );
    }
    if (punched) {
      for (double y = 28; y < size.height - 14; y += 43) {
        canvas.drawCircle(
          Offset(5, y),
          6,
          Paint()..color = const Color(0xFFF1E8D9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperPainter old) =>
      old.color != color || old.ruled != ruled || old.punched != punched;
}

class HomeTape extends StatelessWidget {
  const HomeTape({
    super.key,
    this.width = 96,
    this.angle = -.12,
    this.color = const Color(0xFFDCA98A),
  });
  final double width, angle;
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Transform.rotate(
      angle: angle,
      child: CustomPaint(size: Size(width, 25), painter: _TapePainter(color)),
    ),
  );
}

class _TapePainter extends CustomPainter {
  const _TapePainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(1, 0)
      ..lineTo(size.width - 2, 0)
      ..lineTo(size.width, 5)
      ..lineTo(size.width - 2, 11)
      ..lineTo(size.width, 18)
      ..lineTo(size.width - 1, size.height)
      ..lineTo(1, size.height)
      ..lineTo(3, 17)
      ..lineTo(0, 9)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: .8));
    for (double x = 8; x < size.width - 3; x += 13) {
      for (double y = 5; y < size.height; y += 11) {
        canvas.drawCircle(
          Offset(x + (y > 10 ? 5 : 0), y),
          1.8,
          Paint()..color = Colors.white.withValues(alpha: .78),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TapePainter old) => color != old.color;
}

class HomeInkMark extends StatelessWidget {
  const HomeInkMark({
    super.key,
    this.color = const Color(0xFFD8A34F),
    this.kind = 'rays',
    this.width = 30,
    this.height = 30,
  });
  final Color color;
  final String kind;
  final double width, height;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size(width, height),
      painter: _InkPainter(color, kind),
    ),
  );
}

class _InkPainter extends CustomPainter {
  const _InkPainter(this.color, this.kind);
  final Color color;
  final String kind;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (kind == 'underline') {
      final path = Path()
        ..moveTo(1, s.height * .6)
        ..quadraticBezierTo(
          s.width * .4,
          s.height * .2,
          s.width - 1,
          s.height * .48,
        );
      canvas.drawPath(path, p..strokeWidth = 4);
      canvas.drawLine(
        Offset(s.width * .12, s.height * .9),
        Offset(s.width * .8, s.height * .8),
        p..strokeWidth = .7,
      );
    } else if (kind == 'heart') {
      final path = Path()
        ..moveTo(s.width * .48, s.height * .85)
        ..cubicTo(
          -s.width * .12,
          s.height * .32,
          s.width * .2,
          -s.height * .1,
          s.width * .48,
          s.height * .28,
        )
        ..cubicTo(
          s.width * .82,
          -s.height * .1,
          s.width * 1.12,
          s.height * .34,
          s.width * .48,
          s.height * .85,
        );
      canvas.drawPath(path, p..strokeWidth = 1.3);
    } else {
      canvas.drawLine(
        Offset(s.width * .15, s.height * .55),
        Offset(0, s.height * .28),
        p,
      );
      canvas.drawLine(
        Offset(s.width * .5, s.height * .35),
        Offset(s.width * .42, 0),
        p,
      );
      canvas.drawLine(
        Offset(s.width * .78, s.height * .5),
        Offset(s.width * .98, s.height * .21),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InkPainter old) =>
      old.color != color || old.kind != kind;
}

class HomeClayCorner extends CustomPainter {
  const HomeClayCorner();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, size.height - 110)
      ..cubicTo(65, size.height - 70, 125, size.height - 48, 240, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      p,
      Paint()..color = const Color(0xFFD8B597).withValues(alpha: .28),
    );
    final q = Path()
      ..moveTo(0, size.height - 55)
      ..quadraticBezierTo(80, size.height - 32, 135, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      q,
      Paint()..color = const Color(0xFFC8946E).withValues(alpha: .18),
    );
  }

  @override
  bool shouldRepaint(covariant HomeClayCorner old) => false;
}
