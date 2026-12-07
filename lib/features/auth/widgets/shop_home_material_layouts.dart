part of 'shop_home_template_view.dart';

extension _ReferenceMaterials on ShopHomeTemplateView {
  Widget _refPaper({
    required Widget child,
    double padding = 24,
    bool punched = false,
    bool ruled = false,
    bool folded = false,
  }) {
    Widget content = Padding(padding: EdgeInsets.all(padding), child: child);
    if (folded) {
      content = CustomPaint(
        foregroundPainter: const _FoldedCorner(),
        child: content,
      );
    }
    return PhysicalShape(
      clipBehavior: Clip.antiAlias,
      clipper: const _DeckleClipper(rough: true),
      color: const Color(0xFFFFF7E8),
      elevation: 4,
      shadowColor: const Color(0x44604427),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: .3,
              child: Image.asset(
                _ReferenceAsset.path('paper_stock'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          HomePaper(
            color: const Color(0xCCFFF8EA),
            punched: punched,
            ruled: ruled,
            child: content,
          ),
        ],
      ),
    );
  }

  Widget _refPhotoPrint(
    BuildContext context, {
    required double height,
    double angle = 0,
    bool pin = false,
    bool clip = false,
    bool tape = false,
    bool corners = false,
    bool rough = false,
  }) {
    Widget photo = _photo(context, height: height, radius: 0);
    if (corners) {
      photo = CustomPaint(
        foregroundPainter: const _PhotoCorners(Color(0xFF526344)),
        child: Padding(padding: const EdgeInsets.all(4), child: photo),
      );
    }
    final print = PhysicalShape(
      clipper: _DeckleClipper(rough: rough),
      color: const Color(0xFFFFFCF5),
      elevation: 5,
      shadowColor: const Color(0x556D5133),
      child: Padding(
        padding: EdgeInsets.fromLTRB(9, 9, 9, rough ? 16 : 19),
        child: photo,
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        8,
        clip
            ? 22
            : pin
            ? 15
            : tape
            ? 13
            : 7,
        8,
        10,
      ),
      child: Transform.rotate(
        key: template.id == 'journal'
            ? const ValueKey('journal-tilted-photo')
            : null,
        angle: angle,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            print,
            if (pin)
              const Positioned(
                top: -23,
                left: 0,
                right: 0,
                child: Center(
                  child: _Hardware('brass_pin', width: 55, height: 55),
                ),
              ),
            if (clip)
              Positioned(
                top: -23,
                left: 18,
                child: _ReferenceAsset('paper_clip', width: 47, height: 82),
              ),
            if (tape)
              const Positioned(top: -10, left: 25, child: HomeTape(width: 112)),
          ],
        ),
      ),
    );
  }

  Widget _refNote(
    BuildContext context, {
    bool clipped = false,
    bool hoursInNote = false,
    bool punched = true,
    bool ticket = false,
  }) {
    final note = _refPaper(
      padding: 22,
      punched: punched,
      ruled: !ticket,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '今天店裡',
                  style: TextStyle(
                    fontFamily: ticket ? font : 'KleeOne',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              if (hoursInNote)
                Icon(Icons.pets, size: 21, color: accent.withValues(alpha: .6)),
            ],
          ),
          const SizedBox(height: 12),
          _counts(context, layout: 'list', icons: true, size: 22),
          if (hoursInNote) ...[const SizedBox(height: 16), _hours()],
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: clipped ? 23 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          note,
          if (clipped)
            const Positioned(
              top: -23,
              left: 0,
              right: 0,
              child: Center(
                child: _Hardware('brass_clip', width: 50, height: 62),
              ),
            ),
        ],
      ),
    );
  }

  Widget _refCloth({required Widget child, double padding = 24}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF2),
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33786643),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: _MaterialTexture(
            'linen',
            opacity: .27,
            child: CustomPaint(
              foregroundPainter: const _StitchBorder(Color(0xFFAA9B76)),
              child: Padding(padding: EdgeInsets.all(padding), child: child),
            ),
          ),
        ),
      );

  Widget _refSlab({required Widget child, double padding = 28}) =>
      PhysicalShape(
        clipBehavior: Clip.antiAlias,
        clipper: const _OrganicSlab(),
        color: const Color(0xFFF7ECD9),
        elevation: 6,
        shadowColor: const Color(0x55705232),
        child: CustomPaint(
          foregroundPainter: const _SlabBevel(),
          child: _MaterialTexture(
            'plaster',
            opacity: .65,
            child: Padding(padding: EdgeInsets.all(padding), child: child),
          ),
        ),
      );

  Widget _refGlassPanel({
    required Widget child,
    bool dark = false,
    double padding = 24,
  }) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xAAF9E7C8), width: 1.2),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [const Color(0x99563D27), const Color(0x88402E20)]
                : [const Color(0xAAFFF1DA), const Color(0x88EBD9BD)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x335E4325),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: const _GlassGrain(),
          child: child,
        ),
      ),
    ),
  );

  Widget _windowLight({required Widget child, double opacity = .16}) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: Image.asset(
              _ReferenceAsset.path('window_shadow'),
              fit: BoxFit.fill,
            ),
          ),
        ),
      ),
      child,
    ],
  );

  Widget _relief(double width, double height) => IgnorePointer(
    child: Stack(
      children: [
        Transform.translate(
          offset: const Offset(1.3, 2),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0x887A6247),
              BlendMode.srcIn,
            ),
            child: HomeTemplateArt(
              'olive_branch',
              width: width,
              height: height,
            ),
          ),
        ),
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0xFFFFF8E7),
            BlendMode.srcIn,
          ),
          child: HomeTemplateArt('olive_branch', width: width, height: height),
        ),
      ],
    ),
  );
}

class _ReferenceAsset extends StatelessWidget {
  const _ReferenceAsset(this.kind, {required this.width, this.height});
  final String kind;
  final double width;
  final double? height;
  static String path(String kind) =>
      'assets/images/my_shop_reference_${kind}_v1.png';
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Image.asset(
        path(kind),
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    ),
  );
}

class _OrganicSlab extends CustomClipper<Path> {
  const _OrganicSlab();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * .1, 3)
    ..cubicTo(s.width * .3, -2, s.width * .76, 2, s.width * .9, 6)
    ..quadraticBezierTo(s.width - 1, 8, s.width - 3, s.height * .16)
    ..cubicTo(
      s.width + 1,
      s.height * .4,
      s.width - 3,
      s.height * .72,
      s.width - 6,
      s.height * .9,
    )
    ..quadraticBezierTo(s.width - 9, s.height - 1, s.width * .87, s.height - 4)
    ..cubicTo(
      s.width * .65,
      s.height - 1,
      s.width * .25,
      s.height - 1,
      s.width * .1,
      s.height - 7,
    )
    ..quadraticBezierTo(1, s.height - 9, 4, s.height * .82)
    ..cubicTo(-2, s.height * .62, 2, s.height * .35, 6, s.height * .13)
    ..quadraticBezierTo(8, 3, s.width * .1, 3)
    ..close();
  @override
  bool shouldReclip(covariant _OrganicSlab old) => false;
}

class _SlabBevel extends CustomPainter {
  const _SlabBevel();
  @override
  void paint(Canvas c, Size s) {
    final path = const _OrganicSlab().getClip(s);
    c.drawPath(
      path,
      Paint()
        ..color = const Color(0xBBFFFCF2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(covariant _SlabBevel old) => false;
}

class _GlassGrain extends CustomPainter {
  const _GlassGrain();
  @override
  void paint(Canvas c, Size s) {
    final r = math.Random(5);
    final p = Paint()..color = const Color(0x12FFF7E8);
    for (var i = 0; i < (s.width * s.height / 65).toInt(); i++) {
      c.drawCircle(
        Offset(r.nextDouble() * s.width, r.nextDouble() * s.height),
        .45,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlassGrain old) => false;
}

class _InkSpeckle extends CustomPainter {
  const _InkSpeckle();
  @override
  void paint(Canvas c, Size s) {
    final r = math.Random(7);
    final p = Paint()..color = const Color(0x55FFF1D8);
    for (var i = 0; i < (s.width * s.height / 40).toInt(); i++) {
      c.drawCircle(
        Offset(r.nextDouble() * s.width, r.nextDouble() * s.height),
        r.nextDouble() * .6,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InkSpeckle old) => false;
}

class _MaterialTexture extends StatelessWidget {
  const _MaterialTexture(this.kind, {required this.child, this.opacity = 1});
  final String kind;
  final Widget child;
  final double opacity;
  static String path(String kind) =>
      'assets/images/my_shop_material_${kind}_v1.png';
  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: ValueKey('material-texture-$kind'),
    decoration: BoxDecoration(
      color: (kind == 'linen'
          ? const Color(0xFFFAF6EB)
          : kind == 'walnut'
          ? const Color(0xFF8A5631)
          : const Color(0xFFF8EDDC)),
      image: DecorationImage(
        image: AssetImage(path(kind)),
        colorFilter: kind == 'cork'
            ? const ColorFilter.matrix([
                .66,
                .27,
                .07,
                0,
                0,
                .16,
                .77,
                .07,
                0,
                0,
                .16,
                .27,
                .57,
                0,
                0,
                0,
                0,
                0,
                1,
                0,
              ])
            : null,
        repeat: ImageRepeat.repeat,
        scale: kind == 'linen' ? 2.4 : 1.8,
        opacity: opacity,
      ),
    ),
    child: child,
  );
}

class _Hardware extends StatelessWidget {
  const _Hardware(this.kind, {required this.width, required this.height});
  final String kind;
  final double width, height;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Image.asset(
        _MaterialTexture.path(kind),
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    ),
  );
}

class _StitchBorder extends CustomPainter {
  const _StitchBorder(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & s,
          const Radius.circular(10),
        ).deflate(7),
      );
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (double x = 0; x < metric.length; x += 8) {
        c.drawPath(metric.extractPath(x, math.min(x + 4, metric.length)), pen);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StitchBorder old) => old.color != color;
}

class _StitchRule extends CustomPainter {
  const _StitchRule(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (double x = 0; x < s.width; x += 9) {
      c.drawLine(Offset(x, 5), Offset(x + 5, 5), p);
    }
  }

  @override
  bool shouldRepaint(covariant _StitchRule old) => old.color != color;
}

class _PhotoCorners extends CustomPainter {
  const _PhotoCorners(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = color;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (s.width, 0.0, -1.0, 1.0),
      (0.0, s.height, 1.0, -1.0),
      (s.width, s.height, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(x, y)
        ..lineTo(x + 28 * dx, y)
        ..lineTo(x, y + 28 * dy)
        ..close();
      c.drawShadow(path, const Color(0x66513D24), 2, false);
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoCorners old) => old.color != color;
}

class _FoldedCorner extends CustomPainter {
  const _FoldedCorner();
  @override
  void paint(Canvas c, Size s) {
    final path = Path()
      ..moveTo(s.width - 34, s.height)
      ..quadraticBezierTo(s.width - 5, s.height - 6, s.width, s.height - 34)
      ..lineTo(s.width, s.height)
      ..close();
    c.drawShadow(path, const Color(0x66745B35), 4, false);
    c.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE1CAAA), Color(0xFFFFFDF4)],
        ).createShader(Rect.fromLTWH(s.width - 34, s.height - 34, 34, 34)),
    );
  }

  @override
  bool shouldRepaint(covariant _FoldedCorner old) => false;
}

class _DeckleClipper extends CustomClipper<Path> {
  const _DeckleClipper({required this.rough});
  final bool rough;
  @override
  Path getClip(Size s) {
    if (!rough) return Path()..addRect(Offset.zero & s);
    final p = Path()..moveTo(2, 2);
    for (double x = 0; x <= s.width; x += 7) {
      p.lineTo(x, 2 + math.sin(x * 1.5) * 1.5);
    }
    for (double y = 0; y <= s.height; y += 7) {
      p.lineTo(s.width - 2 + math.sin(y * 1.8) * 1.5, y);
    }
    for (double x = s.width; x >= 0; x -= 7) {
      p.lineTo(x, s.height - 2 + math.sin(x * 1.5) * 1.5);
    }
    for (double y = s.height; y >= 0; y -= 7) {
      p.lineTo(2 + math.sin(y * 1.8) * 1.5, y);
    }
    return p..close();
  }

  @override
  bool shouldReclip(covariant _DeckleClipper old) => old.rough != rough;
}

class _LetterpressBorder extends CustomPainter {
  const _LetterpressBorder(this.color, {this.inset = 2});
  final Color color;
  final double inset;
  @override
  void paint(Canvas c, Size s) {
    final random = math.Random(25);
    final rect = (Offset.zero & s).deflate(inset);
    final path = Path()..addRect(rect);
    final pen = Paint()
      ..color = color.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (double x = 0; x < metric.length; x += 9) {
        c.drawPath(
          metric.extractPath(
            x,
            math.min(metric.length, x + 5 + random.nextDouble() * 3),
          ),
          pen,
        );
      }
    }
    c.drawRect(
      rect.deflate(3),
      Paint()
        ..color = color.withValues(alpha: .3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .5,
    );
  }

  @override
  bool shouldRepaint(covariant _LetterpressBorder old) =>
      old.color != color || old.inset != inset;
}
