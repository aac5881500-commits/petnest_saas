import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:petnest_saas/features/auth/pages/my_shop_qr_page.dart';
import 'package:petnest_saas/features/shop/widgets/environment/environment_photo.dart';
import 'shop_home_template_catalog.dart';
import 'shop_home_template_art.dart';
part 'shop_home_material_layouts.dart';
part 'shop_home_reference_layouts.dart';

class ShopHomeTemplateView extends StatelessWidget {
  const ShopHomeTemplateView({
    super.key,
    required this.template,
    required this.shopName,
    required this.shopId,
    required this.shopCode,
    required this.location,
    required this.coverUrl,
    required this.logoUrl,
    required this.isPublic,
    required this.isOpenNow,
    required this.role,
    required this.serviceText,
    required this.hours,
    required this.onEnter,
    required this.onEditMedia,
    required this.canEdit,
    this.statsFuture,
    this.galleryUrls = const [],
  });
  final ShopHomeTemplate template;
  final String shopName,
      shopId,
      shopCode,
      location,
      coverUrl,
      logoUrl,
      role,
      serviceText,
      hours;
  final bool isPublic, isOpenNow, canEdit;
  final VoidCallback onEnter, onEditMedia;
  final Future<Map<String, int>>? statsFuture;
  final List<String> galleryUrls;
  Color get ink => template.ink;
  Color get accent => template.accent;
  Color get paper => template.background;
  String get font => template.titleFont;
  bool get _physical => const [
    'cork',
    'linen',
    'ceramic',
    'desk_album',
    'letterpress',
    'glass',
  ].contains(template.id);

  @override
  Widget build(BuildContext context) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: template.id == 'evening'
              ? Brightness.dark
              : Brightness.light,
        ).copyWith(
          surface: paper,
          onSurface: ink,
          primary: accent,
          onPrimary: template.id == 'evening' ? paper : Colors.white,
        );
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: scheme,
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: ink,
          displayColor: ink,
          fontFamily: 'NotoSansTC',
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: 'NotoSansTC',
          fontFamilyFallback: const ['NotoSansTC'],
          fontSize: 15,
          height: 1.5,
          color: ink,
        ),
        child: Builder(
          builder: (context) => LayoutBuilder(
            builder: (context, c) {
              final wide =
                  c.maxWidth >= 850 &&
                  MediaQuery.textScalerOf(context).scale(1) < 1.6;
              final layout = switch (template.id) {
                'journal' => _refJournal(context, wide),
                'sage' => _refSage(context, wide),
                'apricot' => _refApricot(context, wide),
                'tea' => _refTea(context, wide),
                'nordic' => _refNordic(context, wide),
                'olive' => _refOlive(context, wide),
                'cafe' => _refCafe(context, wide),
                'rose' => _refRose(context, wide),
                'evening' => _refEvening(context, wide),
                'album' => _refAlbum(context, wide),
                'cork' => _refCork(context, wide),
                'linen' => _refLinen(context, wide),
                'ceramic' => _refCeramic(context, wide),
                'desk_album' => _refDeskAlbum(context, wide),
                'letterpress' => _refLetterpress(context, wide),
                _ => _refGlass(context, wide),
              };
              return Container(
                key: ValueKey('shop-home-template-${template.id}'),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.circular(
                    template.id == 'cafe' ? 6 : 18,
                  ),
                  border: Border.all(color: ink.withValues(alpha: .1)),
                  boxShadow: [
                    BoxShadow(
                      color: ink.withValues(alpha: .06),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: KeyedSubtree(
                  key: ValueKey('template-layout-${template.id}'),
                  child: layout,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _brand(
    BuildContext context,
    bool wide, {
    bool center = false,
    bool publicInline = false,
    double? titleSize,
    double? logoSize,
    bool white = false,
    bool facts = true,
  }) {
    final textColor = white ? const Color(0xFFFFF2DF) : ink;
    final size = titleSize ?? (wide ? (_physical ? 42 : 36) : 27);
    final avatar = logoSize ?? (wide ? 86.0 : 62.0);
    final textile = template.id == 'linen';
    final ceramic = template.id == 'ceramic';
    final stamp = template.id == 'letterpress';
    final logo = Container(
      key: const ValueKey('template-independent-logo'),
      width: avatar,
      height: avatar,
      padding: EdgeInsets.all(ceramic ? 12 : 8),
      decoration: BoxDecoration(
        color: logoUrl.isNotEmpty
            ? Colors.white.withValues(alpha: white ? .9 : .7)
            : textile
            ? const Color(0xFF626B3C)
            : white
            ? const Color(0xFFF4DCB4)
            : accent.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(stamp || textile ? 7 : avatar / 2),
        border: ceramic
            ? Border.all(color: const Color(0xFFFFFAEF), width: 2)
            : null,
        boxShadow: ceramic
            ? const [
                BoxShadow(
                  color: Color(0x447A6349),
                  blurRadius: 5,
                  offset: Offset(2, 4),
                ),
                BoxShadow(
                  color: Color(0x66FFFFFF),
                  blurRadius: 3,
                  offset: Offset(-2, -2),
                ),
              ]
            : null,
      ),
      child: _image(
        logoUrl,
        BoxFit.contain,
        Icon(
          Icons.pets_outlined,
          size: wide ? 40 : 30,
          color: textile ? const Color(0xFFF4E9CB) : accent,
        ),
      ),
    );
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          shopName,
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontFamily: font,
            fontFamilyFallback: const ['NotoSansTC'],
            fontWeight: FontWeight.w800,
            fontVariations: const [ui.FontVariation('wght', 800)],
            fontSize: size,
            height: 1.3,
            color: textColor,
          ),
        ),
        if (location.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: wide ? 19 : 17,
                  color: textColor,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    location,
                    style: TextStyle(
                      fontSize: wide ? 16 : 14,
                      fontWeight: FontWeight.w500,
                      fontVariations: [ui.FontVariation('wght', 500)],
                      color: textColor,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    final brand = Row(
      mainAxisAlignment: center
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (textile)
          CustomPaint(
            foregroundPainter: const _StitchBorder(Color(0xFFC7B77E)),
            child: logo,
          )
        else if (stamp)
          CustomPaint(
            foregroundPainter: _LetterpressBorder(accent, inset: 3),
            child: logo,
          )
        else
          logo,
        SizedBox(width: wide ? 18 : 12),
        Flexible(child: identity),
        if (publicInline) ...[const SizedBox(width: 12), _public()],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        brand,
        if (facts) ...[
          const SizedBox(height: 14),
          _identityFacts(white: white, center: center),
        ],
      ],
    );
  }

  Widget _identityFacts({bool white = false, bool center = false}) {
    final color = white ? const Color(0xFFFFF2DF) : ink;
    Widget badge(IconData icon, String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(child: Text(label)),
        ],
      ),
    );
    return DefaultTextStyle(
      style: TextStyle(
        color: color,
        fontFamily: 'NotoSansTC',
        fontSize: 13,
        height: 1.6,
        fontWeight: FontWeight.w500,
        fontVariations: const [ui.FontVariation('wght', 500)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: center ? WrapAlignment.center : WrapAlignment.start,
            spacing: 7,
            runSpacing: 7,
            children: [
              badge(
                Icons.storefront_outlined,
                '店家編號 ${shopCode.isEmpty ? shopId : shopCode}',
              ),
              badge(
                isOpenNow ? Icons.check_circle_outline : Icons.schedule,
                isOpenNow ? '營業中' : '休息中',
              ),
              if (role.isNotEmpty) badge(Icons.badge_outlined, role),
              if (_physical) _public(),
            ],
          ),
          if (serviceText.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(
                '服務項目 · $serviceText',
                textAlign: center ? TextAlign.center : TextAlign.start,
              ),
            ),
        ],
      ),
    );
  }

  Widget _public() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: isPublic ? const Color(0xFFE5EBCF) : const Color(0xFFE5E2DB),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      isPublic ? '● 公開中' : '未公開',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontVariations: const [ui.FontVariation('wght', 600)],
        color: isPublic ? const Color(0xFF4E673B) : const Color(0xFF69645D),
      ),
    ),
  );

  Widget _brandStatus(
    BuildContext context,
    bool wide, {
    bool center = false,
    bool inline = false,
    double? titleSize,
  }) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      _brand(
        context,
        wide,
        center: center,
        publicInline: inline && wide,
        titleSize: titleSize,
      ),
      if (!(inline && wide))
        Padding(padding: const EdgeInsets.only(top: 12), child: _public()),
    ],
  );

  Widget _actions(
    BuildContext context, {
    bool stacked = false,
    bool pill = false,
    bool center = false,
    double? maxWidth,
  }) {
    final material = _physical;
    final print = template.id == 'letterpress';
    final textile = template.id == 'linen';
    final ceramic = template.id == 'ceramic';
    final radius = pill
        ? 36.0
        : print
        ? 3.0
        : template.id == 'cafe'
        ? 5.0
        : ceramic
        ? 30.0
        : 10.0;
    final hasIcon = const [
      'journal',
      'apricot',
      'nordic',
      'olive',
      'rose',
      'evening',
      'album',
      'glass',
      'desk_album',
    ].contains(template.id);
    Widget primary = FilledButton(
      key: const ValueKey('template-enter'),
      onPressed: onEnter,
      style: FilledButton.styleFrom(
        backgroundColor: material ? Colors.transparent : accent,
        foregroundColor: template.id == 'evening' ? paper : Colors.white,
        minimumSize: const Size(0, 50),
        padding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: print ? 14 : 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (hasIcon) ...[
            const Icon(Icons.storefront_outlined, size: 20),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              '進入我的店',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: font,
                fontSize: print ? 23 : 18,
                fontWeight: FontWeight.w800,
                fontVariations: const [ui.FontVariation('wght', 800)],
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.arrow_forward, size: 20),
        ],
      ),
    );
    if (material) {
      primary = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(Colors.white.withValues(alpha: .08), accent),
              accent,
              Color.alphaBlend(Colors.black.withValues(alpha: .12), accent),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: ceramic ? 8 : 4,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: CustomPaint(
            foregroundPainter: textile
                ? const _StitchBorder(Color(0xFFC1B17C))
                : print
                ? const _LetterpressBorder(Color(0xFFFFE7CF), inset: 5)
                : null,
            child: print
                ? CustomPaint(
                    foregroundPainter: const _InkSpeckle(),
                    child: primary,
                  )
                : primary,
          ),
        ),
      );
    }
    void share() => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => MyShopQrPage(shopCode: shopCode)),
    );
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.share_outlined, size: 19),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '分享我的店',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: font,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontVariations: const [ui.FontVariation('wght', 600)],
              height: 1.35,
            ),
          ),
        ),
      ],
    );
    final Widget secondary = ceramic
        ? TextButton(
            onPressed: shopCode.trim().isEmpty ? null : share,
            style: TextButton.styleFrom(
              foregroundColor: ink,
              minimumSize: const Size(0, 48),
            ),
            child: label,
          )
        : OutlinedButton(
            onPressed: shopCode.trim().isEmpty ? null : share,
            style: OutlinedButton.styleFrom(
              foregroundColor: template.id == 'evening'
                  ? const Color(0xFFF1D6A9)
                  : ink,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              side: BorderSide(
                color: (template.id == 'evening' ? accent : ink).withValues(
                  alpha: .55,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
            child: label,
          );
    Widget body = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              const SizedBox(height: 10),
              if (template.id == 'cork' || print)
                Align(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: SizedBox(width: double.infinity, child: secondary),
                  ),
                )
              else
                secondary,
            ],
          )
        : Row(
            children: [
              Expanded(flex: 6, child: primary),
              const SizedBox(width: 12),
              Expanded(flex: 5, child: secondary),
            ],
          );
    if (maxWidth != null) {
      body = Align(
        alignment: center ? Alignment.center : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: body,
        ),
      );
    }
    return body;
  }

  Widget _photo(
    BuildContext context, {
    required double height,
    double radius = 10,
    bool edit = true,
    Alignment alignment = Alignment.center,
  }) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      height:
          height +
          (coverUrl.isEmpty
              ? (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 1) *
                    110
              : 0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: accent.withValues(alpha: .07),
            child: _image(
              coverUrl,
              BoxFit.cover,
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.photo_outlined, size: 34, color: accent),
                      const SizedBox(height: 8),
                      const Text(
                        '店家照片',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          fontVariations: [ui.FontVariation('wght', 500)],
                        ),
                      ),
                      if (canEdit)
                        TextButton(
                          onPressed: onEditMedia,
                          child: const Text('上傳店家照片'),
                        ),
                    ],
                  ),
                ),
              ),
              alignment: alignment,
            ),
          ),
          if (canEdit && coverUrl.isNotEmpty && edit)
            Positioned(
              right: 10,
              bottom: 10,
              child: TextButton.icon(
                onPressed: onEditMedia,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text(
                  '店家照片',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .92),
                  foregroundColor: ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _image(
    String url,
    BoxFit fit,
    Widget fallback, {
    Alignment alignment = Alignment.center,
  }) {
    if (url.trim().isEmpty) return fallback;
    if (url.startsWith('builtin-env:') || url.startsWith('builtin-about:')) {
      return EnvironmentPhoto(
        imageUrl: url,
        fit: fit,
        alignment: alignment,
        width: double.infinity,
        height: double.infinity,
      );
    }
    if (url.startsWith('asset:')) {
      return Image.asset(
        url.substring(6),
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      url,
      fit: fit,
      alignment: alignment,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }

  Widget _hours({bool block = false, bool light = false}) {
    final color = light ? const Color(0xFFFFF0D8) : ink;
    final time = hours.isEmpty ? '尚未設定' : hours;
    if (block) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                '營業時間',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontVariations: const [ui.FontVariation('wght', 600)],
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            time,
            style: TextStyle(
              fontFamily: font,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              fontVariations: const [ui.FontVariation('wght', 800)],
              height: 1.35,
              color: color,
            ),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.schedule, size: 20, color: color),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '營業時間  $time',
            style: TextStyle(
              fontFamily: font,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontVariations: const [ui.FontVariation('wght', 600)],
              height: 1.5,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _counts(
    BuildContext context, {
    String layout = 'inline',
    bool icons = false,
    bool light = false,
    double size = 24,
  }) {
    final color = light ? const Color(0xFFFFF0D8) : ink;
    if (statsFuture == null) {
      return Text('店務數字尚未提供', style: TextStyle(color: color));
    }
    return FutureBuilder<Map<String, int>>(
      future: statsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('店務數字暫時無法讀取，請稍後重試。', style: TextStyle(color: color));
        }
        final data = snapshot.data;
        final items = [
          ('待確認', 'pendingOrders', Icons.inventory_2_outlined),
          ('轉帳回傳', 'transferUploadedOrders', Icons.credit_card_outlined),
          ('店內會員', 'memberCount', Icons.people_outline),
        ];
        Widget number((String, String, IconData) item) => Text(
          data == null ? '—' : '${data[item.$2] ?? 0}',
          style: TextStyle(
            fontFamily: font,
            fontSize: size,
            fontWeight: FontWeight.w800,
            fontVariations: const [ui.FontVariation('wght', 800)],
            height: 1.25,
            color: template.id == 'journal' || template.id == 'letterpress'
                ? accent
                : color,
          ),
        );
        if (layout == 'list') {
          return Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, color: color.withValues(alpha: .12)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      if (icons) ...[
                        Icon(items[i].$3, size: 20, color: color),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          items[i].$1,
                          style: TextStyle(
                            fontFamily: font,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            fontVariations: const [
                              ui.FontVariation('wght', 500),
                            ],
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      number(items[i]),
                    ],
                  ),
                ),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Container(
                  width: 1,
                  height: layout == 'cells' ? 65 : 36,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: color.withValues(alpha: .17),
                ),
              Expanded(
                child: layout == 'cells'
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (icons)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Icon(items[i].$3, size: 22, color: color),
                            ),
                          Text(
                            items[i].$1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              fontVariations: const [
                                ui.FontVariation('wght', 500),
                              ],
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: number(items[i]),
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (icons) ...[
                            Icon(items[i].$3, size: 20, color: color),
                            const SizedBox(width: 7),
                          ],
                          Flexible(
                            child: Text(
                              items[i].$1,
                              style: TextStyle(
                                fontFamily: font,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                fontVariations: const [
                                  ui.FontVariation('wght', 600),
                                ],
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: number(items[i]),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _summary(
    BuildContext context,
    bool wide, {
    String phone = 'cells',
    bool icons = false,
    bool withHours = true,
    bool light = false,
    bool blockHours = false,
  }) {
    final color = light ? const Color(0xFFFFF0D8) : ink;
    final title = Text(
      '今天店裡',
      style: TextStyle(
        fontFamily: font,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        fontVariations: const [ui.FontVariation('wght', 800)],
        color: color,
        height: 1.5,
      ),
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: 114, child: title),
          Expanded(
            flex: 7,
            child: _counts(context, icons: icons, light: light),
          ),
          if (withHours) ...[
            const SizedBox(width: 22),
            Container(width: 1, height: 58, color: color.withValues(alpha: .2)),
            const SizedBox(width: 22),
            Expanded(
              flex: 3,
              child: _hours(block: blockHours, light: light),
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: 12),
        _counts(
          context,
          layout: phone,
          icons: icons,
          light: light,
          size: phone == 'list' ? 21 : 28,
        ),
        if (withHours) ...[
          const SizedBox(height: 16),
          Divider(height: 1, color: color.withValues(alpha: .18)),
          const SizedBox(height: 13),
          _hours(light: light),
        ],
      ],
    );
  }

  Widget _rule() =>
      Divider(height: 1, thickness: .7, color: ink.withValues(alpha: .22));
  Widget _mediaLink({bool white = false}) => canEdit
      ? TextButton.icon(
          onPressed: onEditMedia,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text(
            '店家照片與 LOGO',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          style: TextButton.styleFrom(
            foregroundColor: white ? const Color(0xFFFFEBD0) : ink,
          ),
        )
      : const SizedBox.shrink();
  String _todayDate() {
    final d = DateTime.now().toUtc().add(const Duration(hours: 8));
    return '${d.month} 月 ${d.day} 日';
  }

  Widget _gallery(BuildContext context, bool wide) {
    if (galleryUrls.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .04),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          children: [
            Icon(Icons.photo_library_outlined),
            SizedBox(width: 12),
            Expanded(child: Text('環境相簿還沒有照片。')),
          ],
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < math.min(2, galleryUrls.length); i++) ...[
          if (i > 0) const SizedBox(width: 14),
          Expanded(
            child: InkWell(
              onTap: () => _openGallery(context, i),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: wide ? 160 : 110,
                      width: double.infinity,
                      child: _image(
                        galleryUrls[i],
                        BoxFit.cover,
                        const Center(child: Icon(Icons.photo_outlined)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '風景 ${i + 1}',
                    style: TextStyle(
                      fontFamily: 'KleeOne',
                      fontSize: 13,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _openGallery(BuildContext context, int initial) {
    var index = initial;
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Dialog(
          child: SizedBox(
            width: 900,
            height: MediaQuery.sizeOf(context).height * .75,
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 16),
                    const Expanded(child: Text('店裡的風景')),
                    IconButton(
                      tooltip: '關閉',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: InteractiveViewer(
                      key: ValueKey('gallery-photo-$index'),
                      child: SizedBox.expand(
                        child: _image(
                          galleryUrls[index],
                          BoxFit.contain,
                          const Center(
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: '上一張',
                      onPressed: index > 0 ? () => update(() => index--) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('${index + 1} / ${galleryUrls.length}'),
                    IconButton(
                      tooltip: '下一張',
                      onPressed: index + 1 < galleryUrls.length
                          ? () => update(() => index++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
