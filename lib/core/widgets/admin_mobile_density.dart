import 'package:flutter/material.dart';

/// A single mobile text treatment for owner tools, including explicit font sizes.
/// Scaling composes with the user's system preference and is never applied twice.
class AdminMobileDensity extends StatelessWidget {
  const AdminMobileDensity({super.key, required this.child});
  final Widget child;

  static TextScaler originalScaler(TextScaler scaler) =>
      scaler is _AdminTextScaler ? scaler.parent : scaler;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width >= 700 || media.textScaler is _AdminTextScaler) {
      return child;
    }
    final base = Theme.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: _AdminTextScaler(media.textScaler)),
      child: Theme(
        data: base.copyWith(
          inputDecorationTheme: base.inputDecorationTheme.copyWith(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          appBarTheme: base.appBarTheme.copyWith(toolbarHeight: 52),
          listTileTheme: base.listTileTheme.copyWith(
            minVerticalPadding: 6,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
        child: child,
      ),
    );
  }
}

class _AdminTextScaler extends TextScaler {
  const _AdminTextScaler(this.parent);
  final TextScaler parent;
  @override
  double scale(double fontSize) => parent.scale(fontSize) * .9;
  @override
  double get textScaleFactor => scale(14) / 14;
  @override
  bool operator ==(Object other) =>
      other is _AdminTextScaler && other.parent == parent;
  @override
  int get hashCode => parent.hashCode;
}
