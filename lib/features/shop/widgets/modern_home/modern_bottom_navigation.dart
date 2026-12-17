import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/features/shop/navigation/frontend_navigation_models.dart';

/// 新版前台底部導覽。正式頁與即時預覽共用這一個 renderer。
class ModernBottomNavigation extends StatelessWidget {
  const ModernBottomNavigation({
    super.key,
    required this.slots,
    required this.theme,
    required this.selectedId,
    required this.appearance,
    required this.surface,
    required this.onSelect,
  });

  static const double attachedHeight = 62;
  static const double pillHeight = 64;
  static const double minimalHeight = 54;
  static const double sideInset = 16;
  static const double floatBottomGap = 12;
  static const double menuButtonSize = 48;
  static const double menuGap = 8;

  final List<FrontendNavigationItem?> slots;
  final HomeThemeModel theme;
  final String selectedId;
  final String appearance;
  final String surface;
  final ValueChanged<FrontendNavigationItem> onSelect;

  static bool isFloating(String appearance) {
    return appearance == FrontendNavigationConfig.appearanceFloatingPill ||
        appearance == FrontendNavigationConfig.appearanceFloatingMinimal ||
        appearance == FrontendNavigationConfig.appearanceFloatingIsland ||
        appearance == FrontendNavigationConfig.appearanceSegmented ||
        appearance == FrontendNavigationConfig.appearanceHomeFocus;
  }

  static double barHeightFor(
    String appearance, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    final extra = (textScaler.scale(13) - 13).clamp(0.0, double.infinity) * 1.6;
    return _baseHeight(appearance) + extra;
  }

  static double _baseHeight(String appearance) {
    switch (appearance) {
      case FrontendNavigationConfig.appearanceFloatingMinimal:
        return minimalHeight;
      case FrontendNavigationConfig.appearanceHomeFocus:
        return 72;
      case FrontendNavigationConfig.appearanceFloatingIsland:
      case FrontendNavigationConfig.appearanceSegmented:
      case FrontendNavigationConfig.appearanceFloatingPill:
        return pillHeight;
      default:
        return attachedHeight;
    }
  }

  /// 底欄佔用的高度，含 SafeArea 與懸浮間距。
  static double slotHeight(
    String appearance,
    double safeBottom, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    final double gap = isFloating(appearance) ? floatBottomGap : 0;
    return barHeightFor(appearance, textScaler: textScaler) + gap + safeBottom;
  }

  /// 店家選單按鈕距離螢幕底端的位置。
  static double menuBottom(
    String appearance,
    double safeBottom, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return slotHeight(appearance, safeBottom, textScaler: textScaler) + menuGap;
  }

  /// 內容要避開底欄與店家選單的底部留白。
  static double contentClearance(
    String appearance,
    double safeBottom, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return menuBottom(appearance, safeBottom, textScaler: textScaler) +
        menuButtonSize +
        12;
  }

  @override
  Widget build(BuildContext context) {
    if (appearance == FrontendNavigationConfig.appearanceDiaryBooking) {
      return ColoredBox(
        key: const ValueKey('attached-navigation-surface'),
        color: theme.cardColor,
        child: SafeArea(
          top: false,
          child: Material(
            color: theme.cardColor,
            child: SizedBox(
              height: barHeightFor(
                appearance,
                textScaler: MediaQuery.textScalerOf(context),
              ),
              child: Row(
                children: [
                  for (int i = 0; i < 5; i++)
                    Expanded(
                      flex: i == 2 ? 16 : 10,
                      child: Builder(
                        builder: (context) {
                          final item = i < slots.length ? slots[i] : null;
                          if (item == null) return const SizedBox.shrink();
                          final selected = item.id == selectedId;
                          final color = selected
                              ? theme.primaryColor
                              : theme.secondaryTextColor;
                          if (i == 2) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Semantics(
                                button: true,
                                selected: selected,
                                label: item.label,
                                child: Material(
                                  color: theme.buttonBackgroundColor,
                                  borderRadius: BorderRadius.circular(24),
                                  child: InkWell(
                                    onTap: () => onSelect(item),
                                    borderRadius: BorderRadius.circular(24),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 10,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              item.icon,
                                              color:
                                                  theme.buttonForegroundColor,
                                              size: 21,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              item.shortLabel,
                                              style: TextStyle(
                                                color:
                                                    theme.buttonForegroundColor,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return Semantics(
                            button: true,
                            selected: selected,
                            label: item.label,
                            child: InkWell(
                              onTap: () => onSelect(item),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(item.icon, color: color, size: 23),
                                      Text(
                                        item.shortLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: color,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (selected)
                                    Positioned(
                                      bottom: 3,
                                      left: 9,
                                      right: 9,
                                      child: Container(
                                        height: 2,
                                        decoration: BoxDecoration(
                                          color: color,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final double safeBottom = MediaQuery.paddingOf(context).bottom;
    final bool floating = isFloating(appearance);
    final double radius =
        appearance == FrontendNavigationConfig.appearanceFloatingMinimal
        ? 18
        : (appearance == FrontendNavigationConfig.appearanceFloatingIsland ||
                  appearance == FrontendNavigationConfig.appearanceSegmented
              ? 16
              : (floating ? 28 : 0));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        floating ? sideInset : 0,
        0,
        floating ? sideInset : 0,
        floating ? floatBottomGap + safeBottom : 0,
      ),
      child: _BarSurface(
        theme: theme,
        surface: surface,
        height: barHeightFor(
          appearance,
          textScaler: MediaQuery.textScalerOf(context),
        ),
        radius: radius,
        attached: !floating,
        bottomInset: floating ? 0 : safeBottom,
        minimal:
            appearance == FrontendNavigationConfig.appearanceFloatingMinimal,
        child: Row(
          children: <Widget>[
            for (int i = 0; i < 5; i++)
              Expanded(
                child: _Slot(
                  item: i < slots.length ? slots[i] : null,
                  theme: theme,
                  surface: surface,
                  selected:
                      i < slots.length &&
                      slots[i] != null &&
                      slots[i]!.id == selectedId,
                  emphasized: i == 2,
                  appearance: appearance,
                  onSelect: onSelect,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BarSurface extends StatelessWidget {
  const _BarSurface({
    required this.theme,
    required this.surface,
    required this.height,
    required this.radius,
    required this.attached,
    required this.bottomInset,
    required this.minimal,
    required this.child,
  });

  final HomeThemeModel theme;
  final String surface;
  final double height;
  final double radius;
  final bool attached;
  final double bottomInset;
  final bool minimal;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double opacity = switch (surface) {
      FrontendNavigationConfig.surfaceTranslucent => 0.76,
      FrontendNavigationConfig.surfaceTransparent => 0.08,
      _ => 0.98,
    };
    final double blur = switch (surface) {
      FrontendNavigationConfig.surfaceTranslucent => 8,
      _ => 0,
    };
    final Color fill = theme.cardColor.withValues(alpha: opacity);
    final BorderRadius shape = BorderRadius.circular(radius);
    final borderColor = surface == FrontendNavigationConfig.surfaceTransparent
        ? theme.textColor.withValues(alpha: 0.28)
        : theme.cardBorderColor.withValues(alpha: 0.8);
    final Widget bar = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: shape,
        border: attached
            ? Border(top: BorderSide(color: borderColor))
            : Border.all(color: borderColor),
        boxShadow: minimal || attached
            ? null
            : <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Padding(
        key: attached ? const ValueKey('attached-navigation-surface') : null,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(height: height, child: child),
      ),
    );
    return ClipRRect(
      borderRadius: shape,
      child: blur <= 0
          ? bar
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: bar,
            ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.item,
    required this.theme,
    required this.surface,
    required this.selected,
    required this.emphasized,
    required this.appearance,
    required this.onSelect,
  });

  final FrontendNavigationItem? item;
  final HomeThemeModel theme;
  final String surface;
  final bool selected;
  final bool emphasized;
  final String appearance;
  final ValueChanged<FrontendNavigationItem> onSelect;

  @override
  Widget build(BuildContext context) {
    if (item == null) {
      return const SizedBox(height: 48);
    }
    final bool transparent =
        surface == FrontendNavigationConfig.surfaceTransparent;
    final Color ink = _inkColor(theme, transparent: transparent);
    final Color color = selected ? theme.primaryColor : ink;
    if (appearance == FrontendNavigationConfig.appearanceUnderline) {
      return Semantics(
        button: true,
        selected: selected,
        label: item!.label,
        child: InkWell(
          onTap: () => onSelect(item!),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item!.icon, size: emphasized ? 27 : 23, color: color),
                    const SizedBox(height: 2),
                    Text(
                      item!.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: color,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Positioned(
                  bottom: 4,
                  left: 10,
                  right: 10,
                  child: Container(
                    key: Key('bottom-nav-underline-${item!.id}'),
                    height: 3,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final double iconSize = emphasized ? 26 : 22;
    final bool segmented =
        appearance == FrontendNavigationConfig.appearanceSegmented;
    final bool focus =
        appearance == FrontendNavigationConfig.appearanceHomeFocus &&
        emphasized;
    final bool island =
        appearance == FrontendNavigationConfig.appearanceFloatingIsland;
    return Semantics(
      button: true,
      selected: selected,
      label: item!.label,
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: segmented ? 3 : 0,
          vertical: segmented ? 4 : 0,
        ),
        decoration: BoxDecoration(
          color: segmented && selected
              ? theme.primaryColor.withValues(alpha: 0.14)
              : null,
          borderRadius: BorderRadius.circular(12),
          border: segmented
              ? Border.all(
                  color: theme.primaryColor.withValues(
                    alpha: selected ? 0.45 : 0.12,
                  ),
                )
              : null,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelect(item!),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: focus
                        ? theme.buttonBackgroundColor
                        : selected
                        ? theme.primaryColor.withValues(
                            alpha: transparent ? 0.16 : 0.12,
                          )
                        : (transparent
                              ? ink.withValues(alpha: 0.08)
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(focus ? 24 : 14),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: focus ? 12 : (emphasized ? 10 : 8),
                      vertical: focus ? 8 : (emphasized ? 3 : 2),
                    ),
                    child: Icon(
                      item!.icon,
                      size: iconSize,
                      color: focus ? theme.buttonForegroundColor : color,
                    ),
                  ),
                ),
                if (island) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: selected ? 16 : 4,
                    height: 3,
                    decoration: BoxDecoration(
                      color: selected ? theme.primaryColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  item!.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _inkColor(HomeThemeModel theme, {required bool transparent}) {
    return theme.textColor.withValues(alpha: transparent ? .88 : .78);
  }
}
