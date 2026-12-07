import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'shop_home_template_catalog.dart';

class ShopHomeBrand extends StatelessWidget {
  const ShopHomeBrand({
    super.key,
    required this.template,
    this.compact = false,
  });
  final ShopHomeTemplate template;
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.pets, color: template.navigationInk, size: compact ? 22 : 27),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          'PetNest',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: template.titleFont,
            fontSize: compact ? 23 : 27,
            fontWeight: FontWeight.w800,
            fontVariations: const [ui.FontVariation('wght', 800)],
            color: template.navigationInk,
          ),
        ),
      ),
      if (!compact) ...[
        const SizedBox(width: 22),
        Container(
          width: 1,
          height: 24,
          color: template.navigationInk.withValues(alpha: .35),
        ),
        const SizedBox(width: 22),
        Text(
          '我的店家',
          style: TextStyle(
            fontFamily: template.titleFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontVariations: const [ui.FontVariation('wght', 700)],
            color: template.navigationInk,
          ),
        ),
      ],
    ],
  );
}

class ShopHomeHeaderMaterial extends StatelessWidget {
  const ShopHomeHeaderMaterial({super.key, required this.template});
  final ShopHomeTemplate template;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: template.navigationBackground,
      image: template.id == 'linen'
          ? const DecorationImage(
              image: AssetImage('assets/images/my_shop_material_linen_v1.png'),
              repeat: ImageRepeat.repeat,
              scale: 2.4,
            )
          : const [
              'journal',
              'desk_album',
              'cafe',
              'ceramic',
            ].contains(template.id)
          ? const DecorationImage(
              image: AssetImage(
                'assets/images/my_shop_reference_paper_stock_v1.png',
              ),
              repeat: ImageRepeat.repeat,
              scale: 2,
              opacity: .22,
            )
          : null,
      border: Border(
        bottom: BorderSide(
          color: template.navigationInk.withValues(alpha: .12),
          width: .7,
        ),
      ),
    ),
  );
}

/// The same brand/material components used by the real AppBar; preview actions are decorative.
class ShopHomePreviewFrame extends StatelessWidget {
  const ShopHomePreviewFrame({
    super.key,
    required this.template,
    required this.child,
  });
  final ShopHomeTemplate template;
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: c.maxWidth < 600 ? 58 : 70,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ShopHomeHeaderMaterial(template: template),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: c.maxWidth < 600 ? 18 : 28,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ShopHomeBrand(
                        template: template,
                        compact: c.maxWidth < 600,
                      ),
                    ),
                    Icon(
                      Icons.notifications_outlined,
                      color: template.navigationInk,
                      size: 22,
                    ),
                    const SizedBox(width: 24),
                    Icon(
                      c.maxWidth < 600
                          ? Icons.menu
                          : Icons.account_circle_outlined,
                      color: template.navigationInk,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    ),
  );
}
