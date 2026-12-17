import 'package:petnest_saas/core/widgets/admin_mobile_density.dart';
import 'package:flutter/material.dart';

/// Shared hotel-management presentation. No navigation, permissions or writes.
class HotelAdminStyle {
  static const canvas = Color(0xFFF5F4EE);
  static const ink = Color(0xFF293B34);
  static const accent = Color(0xFF365F53);
  static const line = Color(0xFFDFE3DB);
  static ThemeData theme(ThemeData base) {
    final colors = base.colorScheme.copyWith(
      primary: accent,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE0EBE4),
      onPrimaryContainer: ink,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: const Color(0xFF52625A),
      outline: const Color(0xFF97A79E),
      outlineVariant: line,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: line),
    );
    return base.copyWith(
      colorScheme: colors,
      scaffoldBackgroundColor: canvas,
      textTheme: base.textTheme
          .apply(bodyColor: ink, displayColor: ink)
          .copyWith(
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
            titleMedium: base.textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.5,
            ),
            bodySmall: base.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              height: 1.45,
              color: colors.onSurfaceVariant,
            ),
          ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: accent, size: 22),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: const Color(0xFFFCFCF8),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: shape,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: base.textTheme.labelLarge?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: shape,
          minimumSize: const Size(0, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape,
          side: const BorderSide(color: line),
          minimumSize: const Size(0, 48),
          foregroundColor: accent,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: shape, foregroundColor: accent),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: colors.primaryContainer,
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        labelStyle: base.textTheme.labelLarge?.copyWith(
          fontSize: 13,
          color: ink,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        labelColor: accent,
        unselectedLabelColor: colors.onSurfaceVariant,
        labelStyle: base.textTheme.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: base.textTheme.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorColor: accent,
        indicatorAnimation: TabIndicatorAnimation.linear,
      ),
      dividerTheme: const DividerThemeData(
        color: line,
        thickness: 1,
        space: 20,
      ),
      listTileTheme: base.listTileTheme.copyWith(
        iconColor: accent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      expansionTileTheme: base.expansionTileTheme.copyWith(
        iconColor: accent,
        textColor: ink,
        collapsedIconColor: colors.onSurfaceVariant,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
        color: accent,
      ),
    );
  }
}

/// Consistent page chrome; original tabs, actions, controllers and callbacks pass through.
class HotelAdminScaffold extends StatelessWidget {
  const HotelAdminScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.resizeToAvoidBottomInset,
    this.backgroundColor,
    this.wide = false,
    this.persistentFooterButtons,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.drawer,
    this.endDrawer,
  });
  final PreferredSizeWidget? appBar;
  final Widget? body,
      bottomNavigationBar,
      floatingActionButton,
      drawer,
      endDrawer;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool? resizeToAvoidBottomInset;
  // Accepted for source compatibility. Hotel pages share a common canvas.
  final Color? backgroundColor;
  final bool wide, extendBody, extendBodyBehindAppBar;
  final List<Widget>? persistentFooterButtons;
  AppBar _header(AppBar bar, ThemeData theme) => AppBar(
    key: bar.key,
    leading: bar.leading,
    automaticallyImplyLeading: bar.automaticallyImplyLeading,
    title: bar.title,
    actions: bar.actions,
    flexibleSpace: bar.flexibleSpace,
    bottom: bar.bottom,
    elevation: 0,
    scrolledUnderElevation: 0,
    notificationPredicate: bar.notificationPredicate,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shape: const Border(bottom: BorderSide(color: HotelAdminStyle.line)),
    backgroundColor: Colors.white,
    foregroundColor: HotelAdminStyle.ink,
    iconTheme: theme.appBarTheme.iconTheme,
    actionsIconTheme: bar.actionsIconTheme,
    primary: bar.primary,
    centerTitle: false,
    excludeHeaderSemantics: bar.excludeHeaderSemantics,
    titleSpacing: bar.titleSpacing,
    toolbarOpacity: bar.toolbarOpacity,
    bottomOpacity: bar.bottomOpacity,
    toolbarHeight: bar.toolbarHeight,
    leadingWidth: bar.leadingWidth,
    toolbarTextStyle: bar.toolbarTextStyle,
    titleTextStyle: theme.appBarTheme.titleTextStyle,
    systemOverlayStyle: bar.systemOverlayStyle,
    forceMaterialTransparency: bar.forceMaterialTransparency,
    clipBehavior: bar.clipBehavior,
  );
  @override
  Widget build(BuildContext context) {
    final base = HotelAdminStyle.theme(Theme.of(context));
    final theme = MediaQuery.sizeOf(context).width < 700
        ? base.copyWith(
            inputDecorationTheme: base.inputDecorationTheme.copyWith(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          )
        : base;
    return AdminMobileDensity(
      child: Theme(
        data: theme,
        child: Scaffold(
          appBar: appBar is AppBar ? _header(appBar as AppBar, theme) : appBar,
          backgroundColor: HotelAdminStyle.canvas,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: floatingActionButtonLocation,
          persistentFooterButtons: persistentFooterButtons,
          extendBody: extendBody,
          extendBodyBehindAppBar: extendBodyBehindAppBar,
          drawer: drawer,
          endDrawer: endDrawer,
          bottomNavigationBar: bottomNavigationBar == null
              ? null
              : DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: HotelAdminStyle.line),
                    ),
                  ),
                  child: bottomNavigationBar,
                ),
          body: body == null
              ? null
              : ColoredBox(
                  color: HotelAdminStyle.canvas,
                  child: LayoutBuilder(
                    builder: (context, box) => Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: wide ? double.infinity : 1120,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: box.maxHeight,
                          child: Padding(
                            padding: wide
                                ? EdgeInsets.zero
                                : EdgeInsets.symmetric(
                                    horizontal: box.maxWidth < 600 ? 4 : 16,
                                    vertical: 8,
                                  ),
                            child: body,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
