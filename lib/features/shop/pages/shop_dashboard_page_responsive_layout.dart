part of 'shop_dashboard_page.dart';

class _DashboardMetrics {
  const _DashboardMetrics({
    required this.density,
    required this.appBarTitleSize,
    required this.tabHeight,
    required this.tabIconSize,
    required this.tabIconGap,
    required this.tabLabelSelected,
    required this.tabLabelUnselected,
    required this.tabLabelPadH,
    required this.tabIndicatorHeight,
    required this.pagePadH,
    required this.pagePadV,
    required this.itemGap,
    required this.sectionGap,
    required this.sectionPad,
    required this.sectionRadius,
    required this.sectionTitleSize,
    required this.sectionBarW,
    required this.sectionBarH,
    required this.sectionTitleGap,
    required this.tileMinHeight,
    required this.tilePadH,
    required this.tilePadV,
    required this.iconBox,
    required this.iconSize,
    required this.iconRadius,
    required this.iconTextGap,
    required this.titleSize,
    required this.titleHeight,
    required this.subtitleSize,
    required this.subtitleHeight,
    required this.titleSubtitleGap,
    required this.chevronSize,
    required this.badgeMin,
    required this.badgeFont,
    required this.cardRadius,
    required this.cardShadowBlur,
    required this.cardShadowAlpha,
  });

  final _DashboardDensity density;
  final double appBarTitleSize;
  final double tabHeight;
  final double tabIconSize;
  final double tabIconGap;
  final double tabLabelSelected;
  final double tabLabelUnselected;
  final double tabLabelPadH;
  final double tabIndicatorHeight;
  final double pagePadH;
  final double pagePadV;
  final double itemGap;
  final double sectionGap;
  final double sectionPad;
  final double sectionRadius;
  final double sectionTitleSize;
  final double sectionBarW;
  final double sectionBarH;
  final double sectionTitleGap;
  final double tileMinHeight;
  final double tilePadH;
  final double tilePadV;
  final double iconBox;
  final double iconSize;
  final double iconRadius;
  final double iconTextGap;
  final double titleSize;
  final double titleHeight;
  final double subtitleSize;
  final double subtitleHeight;
  final double titleSubtitleGap;
  final double chevronSize;
  final double badgeMin;
  final double badgeFont;
  final double cardRadius;
  final double cardShadowBlur;
  final double cardShadowAlpha;

  bool get isPhone => density == _DashboardDensity.phone;
  bool get isDesktop => density == _DashboardDensity.desktop;
}

enum _DashboardDensity { phone, tablet, desktop }

class _DashboardLayout {
  static const Color pageBg = Color(0xFFF7F8FC);
  static const Color ink = Color(0xFF20242C);
  static const Color muted = Color(0xFF667085);
  static const Color cardBorder = Color(0xFFE6EAF0);
  static const double phoneBreakpoint = 720;
  static const double desktopBreakpoint = 1100;
  static const double tabletMaxWidth = 1000;
  static const double desktopMaxWidth = 1280;
  static const double minComfortableTripleCol = 920;

  static const _DashboardMetrics phone = _DashboardMetrics(
    density: _DashboardDensity.phone,
    appBarTitleSize: 18,
    tabHeight: 45,
    tabIconSize: 18,
    tabIconGap: 2,
    tabLabelSelected: 12,
    tabLabelUnselected: 11.5,
    tabLabelPadH: 10,
    tabIndicatorHeight: 2.5,
    pagePadH: 10,
    pagePadV: 10,
    itemGap: 7,
    sectionGap: 15,
    sectionPad: 0,
    sectionRadius: 14,
    sectionTitleSize: 14,
    sectionBarW: 3,
    sectionBarH: 14,
    sectionTitleGap: 8,
    tileMinHeight: 60,
    tilePadH: 10,
    tilePadV: 8,
    iconBox: 34,
    iconSize: 18,
    iconRadius: 10,
    iconTextGap: 10,
    titleSize: 15,
    titleHeight: 1.18,
    subtitleSize: 12,
    subtitleHeight: 1.25,
    titleSubtitleGap: 2,
    chevronSize: 18,
    badgeMin: 22,
    badgeFont: 11,
    cardRadius: 14,
    cardShadowBlur: 8,
    cardShadowAlpha: 0.035,
  );

  static const _DashboardMetrics tablet = _DashboardMetrics(
    density: _DashboardDensity.tablet,
    appBarTitleSize: 20,
    tabHeight: 52,
    tabIconSize: 20,
    tabIconGap: 3,
    tabLabelSelected: 13,
    tabLabelUnselected: 12,
    tabLabelPadH: 16,
    tabIndicatorHeight: 3,
    pagePadH: 20,
    pagePadV: 18,
    itemGap: 11,
    sectionGap: 18,
    sectionPad: 16,
    sectionRadius: 18,
    sectionTitleSize: 16,
    sectionBarW: 4,
    sectionBarH: 16,
    sectionTitleGap: 12,
    tileMinHeight: 76,
    tilePadH: 14,
    tilePadV: 14,
    iconBox: 42,
    iconSize: 22,
    iconRadius: 12,
    iconTextGap: 12,
    titleSize: 16,
    titleHeight: 1.22,
    subtitleSize: 13,
    subtitleHeight: 1.3,
    titleSubtitleGap: 3,
    chevronSize: 20,
    badgeMin: 24,
    badgeFont: 12,
    cardRadius: 16,
    cardShadowBlur: 10,
    cardShadowAlpha: 0.045,
  );

  static const _DashboardMetrics desktop = _DashboardMetrics(
    density: _DashboardDensity.desktop,
    appBarTitleSize: 22,
    tabHeight: 56,
    tabIconSize: 22,
    tabIconGap: 4,
    tabLabelSelected: 14,
    tabLabelUnselected: 13,
    tabLabelPadH: 20,
    tabIndicatorHeight: 3,
    pagePadH: 26,
    pagePadV: 22,
    itemGap: 13,
    sectionGap: 22,
    sectionPad: 19,
    sectionRadius: 20,
    sectionTitleSize: 17,
    sectionBarW: 4,
    sectionBarH: 18,
    sectionTitleGap: 12,
    tileMinHeight: 84,
    tilePadH: 16,
    tilePadV: 16,
    iconBox: 46,
    iconSize: 24,
    iconRadius: 13,
    iconTextGap: 14,
    titleSize: 16.5,
    titleHeight: 1.22,
    subtitleSize: 13.5,
    subtitleHeight: 1.32,
    titleSubtitleGap: 4,
    chevronSize: 21,
    badgeMin: 24,
    badgeFont: 12,
    cardRadius: 16,
    cardShadowBlur: 12,
    cardShadowAlpha: 0.05,
  );

  static _DashboardMetrics metrics(double width) {
    if (width < phoneBreakpoint) return phone;
    if (width < desktopBreakpoint) return tablet;
    return desktop;
  }

  static int columns(double pageWidth, {double availableWidth = 0}) {
    final double inner = availableWidth > 0 ? availableWidth : pageWidth;
    if (inner < phoneBreakpoint) return 1;
    if (inner < desktopBreakpoint) return 2;
    if (inner < minComfortableTripleCol) return 2;
    return 3;
  }

  static double maxContentWidth(double width) {
    if (width < phoneBreakpoint) return width;
    if (width < desktopBreakpoint) return tabletMaxWidth;
    return desktopMaxWidth;
  }

  static BoxDecoration cardDecorationFor(_DashboardMetrics metrics) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(metrics.cardRadius),
      border: Border.all(color: cardBorder),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: metrics.cardShadowAlpha),
          blurRadius: metrics.cardShadowBlur,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

class _DashboardWorkspaceScope extends InheritedWidget {
  const _DashboardWorkspaceScope({required this.enabled, required super.child});
  final bool enabled;
  static _DashboardWorkspaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DashboardWorkspaceScope>();
  @override
  bool updateShouldNotify(_DashboardWorkspaceScope oldWidget) =>
      enabled != oldWidget.enabled;
}

class _BasicInfoWideScope extends InheritedWidget {
  const _BasicInfoWideScope({required this.enabled, required super.child});
  final bool enabled;
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_BasicInfoWideScope>()
          ?.enabled ??
      false;
  @override
  bool updateShouldNotify(_BasicInfoWideScope oldWidget) =>
      enabled != oldWidget.enabled;
}

class _DashboardResponsiveBody extends StatelessWidget {
  const _DashboardResponsiveBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final double pageWidth = MediaQuery.sizeOf(context).width;
    final _DashboardMetrics metrics = _DashboardLayout.metrics(pageWidth);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _DashboardLayout.maxContentWidth(pageWidth),
        ),
        child: ListView(
          cacheExtent: ShopFeatureTourScope.maybeOf(context)?.active == true
              ? double.maxFinite
              : null,
          padding: EdgeInsets.fromLTRB(
            metrics.pagePadH,
            metrics.pagePadV,
            metrics.pagePadH,
            metrics.pagePadV,
          ),
          children: [
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0 && children[i] is! ShopOpeningProgress)
                SizedBox(height: metrics.sectionGap),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardSection extends StatelessWidget {
  const _DashboardSection({
    this.title,
    required this.children,
    this.preferredColumns,
    this.compact = false,
  });
  final int? preferredColumns;
  final bool compact;

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final ColorScheme colors = Theme.of(context).colorScheme;
    final _DashboardMetrics metrics = _DashboardLayout.metrics(
      MediaQuery.sizeOf(context).width,
    );
    final Widget header = title == null
        ? const SizedBox.shrink()
        : Padding(
            padding: EdgeInsets.only(bottom: metrics.sectionTitleGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: metrics.sectionBarW,
                      height: metrics.sectionBarH,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title!,
                        style: TextStyle(
                          fontSize: metrics.sectionTitleSize,
                          fontWeight: FontWeight.w700,
                          color: _DashboardLayout.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                if (metrics.isDesktop) ...[
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: _DashboardLayout.cardBorder,
                  ),
                ],
              ],
            ),
          );
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        _DashboardMenuGrid(
          preferredColumns: preferredColumns,
          singleColumn:
              _BasicInfoWideScope.of(context) &&
              (title == '會員系統' || title == '後台管理'),
          children: children
              .map(
                (child) =>
                    child is _MenuTile &&
                        shopTourTopics.any((t) => t.id == child.destinationId)
                    ? ShopTourAnchor(
                        ids: ['entry:${child.destinationId}'],
                        child: child,
                      )
                    : child,
              )
              .toList(),
        ),
      ],
    );
    if (metrics.isPhone) return body;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(
        compact || _BasicInfoWideScope.of(context) ? 16 : metrics.sectionPad,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          compact || _BasicInfoWideScope.of(context)
              ? 16
              : metrics.sectionRadius,
        ),
        border: Border.all(color: _DashboardLayout.cardBorder),
        boxShadow: metrics.isDesktop
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: body,
    );
  }
}

class _DashboardMenuGrid extends StatelessWidget {
  const _DashboardMenuGrid({
    required this.children,
    this.singleColumn = false,
    this.preferredColumns,
  });
  final int? preferredColumns;
  final bool singleColumn;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double pageWidth = MediaQuery.sizeOf(context).width;
        final _DashboardMetrics metrics = _DashboardLayout.metrics(pageWidth);
        final int cols = preferredColumns != null
            ? ((constraints.maxWidth + metrics.itemGap) /
                      (280 + metrics.itemGap))
                  .floor()
                  .clamp(1, preferredColumns!)
                  .toInt()
            : singleColumn
            ? 1
            : _BasicInfoWideScope.of(context)
            ? (constraints.maxWidth >= 940 ? 3 : 2)
            : _DashboardLayout.columns(
                pageWidth,
                availableWidth: constraints.maxWidth,
              );
        final double gap = metrics.itemGap;
        final double width = constraints.maxWidth;
        final double itemWidth = cols == 1
            ? width
            : (width - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final Widget child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
