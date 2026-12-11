part of 'shop_home_template_view.dart';

/// Compositions follow the numbered reference boards, including their mobile order.
extension _ReferenceLayouts on ShopHomeTemplateView {
  Widget _refJournal(BuildContext context, bool wide) {
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _brandStatus(context, wide, titleSize: wide ? 36 : 27),
        const SizedBox(height: 26),
        _actions(context, stacked: true),
      ],
    );
    final photo = _refPhotoPrint(
      context,
      height: wide ? 365 : 210,
      angle: .026,
      tape: true,
    );
    return _PaperStock(
      child: Padding(
        padding: EdgeInsets.all(wide ? 30 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  Expanded(flex: 4, child: identity),
                  const SizedBox(width: 26),
                  Expanded(flex: 7, child: photo),
                ],
              )
            else ...[
              photo,
              const SizedBox(height: 20),
              identity,
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                HomeTemplateArt(
                  'cat_sleep',
                  width: wide ? 155 : 95,
                  height: wide ? 70 : 48,
                ),
                Expanded(
                  child: CustomPaint(
                    painter: _StitchRule(accent.withValues(alpha: .55)),
                    child: const SizedBox(height: 7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (wide)
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 82),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: accent.withValues(alpha: .35),
                        ),
                      ),
                      child: _summary(
                        context,
                        true,
                        icons: true,
                        blockHours: true,
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: HomeTemplateArt('cat_sit', width: 90, height: 125),
                  ),
                ],
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: .35)),
                ),
                child: _summary(
                  context,
                  false,
                  phone: 'list',
                  icons: true,
                  withHours: false,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _hours()),
                  const HomeTemplateArt('cat_sleep', width: 80, height: 40),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _refSage(BuildContext context, bool wide) {
    final identity = Column(
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        _brandStatus(context, wide, center: !wide, titleSize: wide ? 40 : 27),
        if (!wide) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(16),
            ),
            child: _summary(context, false, withHours: false),
          ),
        ],
        SizedBox(height: wide ? 28 : 16),
        _actions(
          context,
          stacked: true,
          pill: true,
          maxWidth: wide ? 340 : null,
          center: !wide,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _mediaLink()),
            const HomeTemplateArt('olive_branch', width: 90, height: 70),
          ],
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.all(wide ? 28 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Row(
              children: [
                Expanded(
                  flex: 7,
                  child: _photo(context, height: 430, radius: 10),
                ),
                const SizedBox(width: 30),
                Expanded(flex: 4, child: identity),
              ],
            )
          else ...[
            identity,
            const SizedBox(height: 12),
            _photo(context, height: 168, radius: 10),
          ],
          const SizedBox(height: 18),
          _rule(),
          const SizedBox(height: 16),
          if (wide)
            _summary(context, true, icons: true, blockHours: true)
          else
            _hours(),
        ],
      ),
    );
  }

  Widget _refApricot(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _photo(context, height: wide ? 330 : 205, radius: 18),
      Padding(
        padding: EdgeInsets.all(wide ? 28 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bannerIdentity(context, wide, pill: true),
            const SizedBox(height: 24),
            Container(
              padding: EdgeInsets.all(wide ? 22 : 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF9E6D8),
                borderRadius: BorderRadius.circular(22),
              ),
              child: _summary(context, wide, icons: true, blockHours: true),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _refTea(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _photo(context, height: wide ? 365 : 225, radius: 0),
      Padding(
        padding: EdgeInsets.fromLTRB(wide ? 36 : 20, 24, wide ? 36 : 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bannerIdentity(context, wide, titleSize: wide ? 42 : 29),
            const SizedBox(height: 26),
            _rule(),
            const SizedBox(height: 24),
            _summary(context, wide, blockHours: true),
          ],
        ),
      ),
    ],
  );

  Widget _refNordic(BuildContext context, bool wide) {
    final stats = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE3EDF1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.today_outlined, color: accent, size: 20),
              const SizedBox(width: 8),
              Text(
                '今天店裡',
                style: TextStyle(
                  fontFamily: font,
                  fontWeight: FontWeight.w800,
                  fontVariations: const [ui.FontVariation('wght', 800)],
                  fontSize: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _counts(context, layout: 'cells', size: 29),
        ],
      ),
    );
    final hoursCard = Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFECEEE8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: _hours(block: true),
    );
    return Padding(
      padding: EdgeInsets.all(wide ? 22 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _photo(context, height: wide ? 330 : 205, radius: 12),
          const SizedBox(height: 24),
          _bannerIdentity(context, wide),
          const SizedBox(height: 24),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: stats),
                const SizedBox(width: 18),
                Expanded(flex: 4, child: hoursCard),
              ],
            )
          else ...[
            stats,
            const SizedBox(height: 14),
            hoursCard,
          ],
        ],
      ),
    );
  }

  Widget _refOlive(BuildContext context, bool wide) => CustomPaint(
    painter: const HomeClayCorner(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _photo(context, height: wide ? 350 : 220, radius: 0),
        Padding(
          padding: EdgeInsets.all(wide ? 28 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bannerIdentity(context, wide, pill: true),
              const SizedBox(height: 24),
              Stack(
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, wide ? 24 : 34),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3ECDD),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: _summary(
                      context,
                      wide,
                      phone: 'list',
                      icons: true,
                      blockHours: true,
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: HomeTemplateArt(
                      'olive_branch',
                      width: 80,
                      height: 50,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _refCafe(BuildContext context, bool wide) => _PaperStock(
    opacity: .35,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _photo(context, height: wide ? 350 : 215, radius: 0),
        Padding(
          padding: EdgeInsets.all(wide ? 30 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bannerIdentity(context, wide, titleSize: wide ? 40 : 28),
              const SizedBox(height: 24),
              _rule(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    '今天店裡',
                    style: TextStyle(
                      fontFamily: font,
                      fontWeight: FontWeight.w800,
                      fontVariations: const [ui.FontVariation('wght', 800)],
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      _todayDate(),
                      style: TextStyle(color: accent, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _counts(
                context,
                layout: wide ? 'inline' : 'cells',
                icons: true,
                size: wide ? 25 : 26,
              ),
              const SizedBox(height: 20),
              _rule(),
              const SizedBox(height: 18),
              _hours(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _refRose(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _photo(context, height: wide ? 350 : 215, radius: 0),
      Padding(
        padding: EdgeInsets.all(wide ? 28 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bannerIdentity(context, wide),
            const SizedBox(height: 24),
            Stack(
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, wide ? 38 : 56),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: .3)),
                  ),
                  child: _summary(context, wide, icons: true, blockHours: true),
                ),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: HomeTemplateArt('rose_branch', width: 135, height: 75),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );

  Widget _refEvening(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Stack(
        children: [
          _photo(context, height: wide ? 420 : 250, radius: 0, edit: false),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .55, 1],
                    colors: [
                      Colors.transparent,
                      paper.withValues(alpha: .1),
                      paper,
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (MediaQuery.textScalerOf(context).scale(1) < 1.4 &&
              shopName.length < 18)
            Positioned(
              left: wide ? 32 : 20,
              right: wide ? 32 : 20,
              bottom: 14,
              child: _brand(
                context,
                wide,
                titleSize: wide ? 44 : 28,
                white: true,
                facts: false,
              ),
            ),
        ],
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 8, wide ? 32 : 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (MediaQuery.textScalerOf(context).scale(1) >= 1.4 ||
                shopName.length >= 18) ...[
              _brand(context, wide, white: true, facts: false),
              const SizedBox(height: 16),
            ],
            Wrap(
              spacing: 18,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [_public(), _mediaLink(white: true)],
            ),
            const SizedBox(height: 14),
            _identityFacts(white: true),
            const SizedBox(height: 20),
            _actions(context, stacked: !wide, maxWidth: wide ? 620 : null),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF423329),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent.withValues(alpha: .18)),
              ),
              child: _summary(
                context,
                wide,
                phone: 'list',
                icons: true,
                light: true,
                blockHours: true,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _refAlbum(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _photo(context, height: wide ? 325 : 210, radius: 0),
      Padding(
        padding: EdgeInsets.all(wide ? 28 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bannerIdentity(context, wide),
            const SizedBox(height: 22),
            _rule(),
            const SizedBox(height: 20),
            _summary(context, wide),
            const SizedBox(height: 20),
            _rule(),
            const SizedBox(height: 18),
            _gallery(context, wide),
          ],
        ),
      ),
    ],
  );

  Widget _refCork(BuildContext context, bool wide) {
    final identity = _refPaper(
      padding: wide ? 34 : 20,
      folded: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _brand(context, wide, center: wide, titleSize: wide ? 42 : 29),
          SizedBox(height: wide ? 30 : 18),
          if (wide)
            Align(child: _hours())
          else
            Row(
              children: [
                Expanded(child: _hours()),
                const HomeTemplateArt('cat_sleep', width: 90, height: 42),
              ],
            ),
          const SizedBox(height: 28),
          _actions(
            context,
            stacked: true,
            maxWidth: wide ? 380 : null,
            center: true,
          ),
          if (wide) ...[
            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerRight,
              child: HomeTemplateArt('cat_sleep', width: 205, height: 95),
            ),
          ],
        ],
      ),
    );
    final tacked = Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          identity,
          const Positioned(
            top: -24,
            left: 0,
            right: 0,
            child: Center(child: _Hardware('brass_pin', width: 58, height: 58)),
          ),
        ],
      ),
    );
    final photo = _refPhotoPrint(
      context,
      height: wide ? 280 : 200,
      angle: -.035,
      pin: !wide,
      tape: wide,
    );
    final note = _refNote(context, clipped: true);
    return _MaterialTexture(
      'cork',
      child: _windowLight(
        opacity: .13,
        child: Padding(
          padding: EdgeInsets.all(wide ? 38 : 18),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (wide)
                Padding(
                  padding: const EdgeInsets.only(left: 30),
                  child: Row(
                    children: [
                      Expanded(flex: 6, child: tacked),
                      const SizedBox(width: 28),
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [photo, const SizedBox(height: 18), note],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    photo,
                    const SizedBox(height: 14),
                    tacked,
                    const SizedBox(height: 25),
                    note,
                  ],
                ),
              if (wide)
                const Positioned(
                  left: -29,
                  top: 95,
                  child: _ReferenceAsset(
                    'dried_flowers',
                    width: 115,
                    height: 270,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _refLinen(BuildContext context, bool wide) {
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _brand(context, wide, titleSize: wide ? 42 : 29),
        const SizedBox(height: 22),
        CustomPaint(
          painter: const _StitchRule(Color(0xFFAA9B76)),
          child: const SizedBox(height: 8),
        ),
        const SizedBox(height: 12),
        _hours(),
        const SizedBox(height: 24),
        _actions(context, stacked: true),
      ],
    );
    final photo = CustomPaint(
      foregroundPainter: const _PhotoCorners(Color(0xFFD5C6AA)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: _photo(context, height: wide ? 410 : 205, radius: 1),
      ),
    );
    return _MaterialTexture(
      'linen',
      child: Padding(
        padding: EdgeInsets.all(wide ? 28 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  Expanded(flex: 6, child: photo),
                  const SizedBox(width: 26),
                  Expanded(flex: 5, child: _refCloth(child: identity)),
                ],
              )
            else ...[
              photo,
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: identity,
              ),
            ],
            const SizedBox(height: 24),
            _refCloth(
              padding: 18,
              child: _summary(context, wide, withHours: false),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: const _StitchRule(Color(0xFF9A865C)),
                    child: const SizedBox(height: 9),
                  ),
                ),
                const _Hardware('embroidery_cat', width: 105, height: 48),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _refCeramic(BuildContext context, bool wide) {
    final identity = _refSlab(
      padding: wide ? 32 : 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _brand(context, wide, titleSize: wide ? 43 : 29),
          const SizedBox(height: 28),
          _hours(),
          const SizedBox(height: 26),
          _actions(context, stacked: !wide),
        ],
      ),
    );
    final photo = _refSlab(
      padding: 8,
      child: _photo(context, height: wide ? 355 : 205, radius: 13),
    );
    return _MaterialTexture(
      'plaster',
      child: _windowLight(
        opacity: .12,
        child: Padding(
          padding: EdgeInsets.all(wide ? 34 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Row(
                  children: [
                    SizedBox(width: 45, child: _relief(60, 240)),
                    Expanded(flex: 6, child: identity),
                    const SizedBox(width: 28),
                    Expanded(flex: 5, child: photo),
                  ],
                )
              else ...[
                photo,
                const SizedBox(height: 24),
                identity,
              ],
              const SizedBox(height: 28),
              _summary(
                context,
                wide,
                phone: 'list',
                icons: true,
                withHours: false,
              ),
              const SizedBox(height: 18),
              _rule(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _refDeskAlbum(BuildContext context, bool wide) {
    final photo = _refPhotoPrint(
      context,
      height: wide ? 420 : 210,
      angle: wide ? -.035 : 0,
      clip: wide,
      corners: !wide,
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _brand(context, wide, titleSize: wide ? 42 : 28),
        const SizedBox(height: 26),
        _actions(context, stacked: !wide),
        const SizedBox(height: 24),
        _refNote(context, hoursInNote: true),
      ],
    );
    return _MaterialTexture(
      'walnut',
      child: Padding(
        padding: EdgeInsets.all(wide ? 24 : 14),
        child: LayoutBuilder(
          builder: (context, c) => Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(
                  _ReferenceAsset.path(wide ? 'book_spread' : 'book_page'),
                ),
                fit: BoxFit.fill,
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              wide ? 38 : 22,
              wide ? 34 : 26,
              wide ? 38 : 22,
              wide ? 40 : 30,
            ),
            child: wide
                ? Row(
                    children: [
                      Expanded(child: photo),
                      const SizedBox(width: 55),
                      Expanded(child: identity),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [photo, const SizedBox(height: 22), identity],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _refLetterpress(BuildContext context, bool wide) {
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _brand(context, wide, titleSize: wide ? 46 : 29),
        const SizedBox(height: 24),
        _rule(),
        const SizedBox(height: 18),
        _hours(),
        const SizedBox(height: 26),
        _actions(context, stacked: true),
        const SizedBox(height: 12),
        const Align(
          alignment: Alignment.centerLeft,
          child: _Hardware('stamp_cat', width: 155, height: 85),
        ),
      ],
    );
    final photo = _refPhotoPrint(
      context,
      height: wide ? 420 : 235,
      angle: .045,
      clip: true,
      rough: true,
    );
    final note = _refNote(context, punched: false, ticket: true);
    return _PaperStock(
      opacity: .7,
      child: Padding(
        padding: EdgeInsets.all(wide ? 20 : 12),
        child: CustomPaint(
          foregroundPainter: _LetterpressBorder(accent),
          child: Padding(
            padding: EdgeInsets.all(wide ? 24 : 16),
            child: wide
                ? Row(
                    children: [
                      Expanded(flex: 5, child: identity),
                      const SizedBox(width: 28),
                      Expanded(flex: 5, child: photo),
                      const SizedBox(width: 24),
                      Expanded(flex: 3, child: note),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _brand(context, false, titleSize: 29),
                      const SizedBox(height: 14),
                      _hours(),
                      const SizedBox(height: 16),
                      photo,
                      const SizedBox(height: 20),
                      note,
                      const SizedBox(height: 22),
                      _actions(context, stacked: true),
                      const SizedBox(height: 8),
                      const Align(
                        alignment: Alignment.centerRight,
                        child: _Hardware('stamp_cat', width: 110, height: 60),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _refGlass(BuildContext context, bool wide) {
    final identity = _refGlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _brand(context, wide, titleSize: wide ? 43 : 29),
          const SizedBox(height: 28),
          _actions(context, stacked: !wide),
          const SizedBox(height: 22),
          _rule(),
          const SizedBox(height: 18),
          _hours(),
        ],
      ),
    );
    final photo = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xAAFFF0D4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55412E15),
            blurRadius: 20,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: _photo(context, height: wide ? 425 : 225, radius: 10),
    );
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: coverUrl.isEmpty
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF4A3521),
                            Color(0xFFB18B51),
                            Color(0xFF4C5432),
                          ],
                        ),
                      ),
                    )
                  : _image(
                      coverUrl,
                      BoxFit.cover,
                      const ColoredBox(color: Color(0xFF6C5030)),
                    ),
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x66311F10))),
          Padding(
            padding: EdgeInsets.all(wide ? 32 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide)
                  LayoutBuilder(
                    builder: (context, c) => Row(
                      children: [
                        Expanded(child: photo),
                        Align(
                          widthFactor: .8,
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            width: c.maxWidth * .54,
                            child: identity,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  photo,
                  const SizedBox(height: 12),
                  identity,
                ],
                const SizedBox(height: 24),
                _refGlassPanel(
                  dark: true,
                  padding: 20,
                  child: _summary(
                    context,
                    wide,
                    phone: 'list',
                    icons: true,
                    withHours: false,
                    light: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerIdentity(
    BuildContext context,
    bool wide, {
    bool pill = false,
    double? titleSize,
  }) {
    final brand = _brandStatus(
      context,
      wide,
      inline: true,
      titleSize: titleSize,
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          brand,
          const SizedBox(height: 22),
          _actions(context, stacked: true, pill: pill),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 6, child: brand),
        const SizedBox(width: 24),
        Expanded(flex: 5, child: _actions(context, pill: pill)),
      ],
    );
  }
}

class _PaperStock extends StatelessWidget {
  const _PaperStock({required this.child, this.opacity = .55});
  final Widget child;
  final double opacity;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      image: DecorationImage(
        image: AssetImage(_ReferenceAsset.path('paper_stock')),
        repeat: ImageRepeat.repeat,
        scale: 2,
        opacity: opacity,
      ),
    ),
    child: child,
  );
}
