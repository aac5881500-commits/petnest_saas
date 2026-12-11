import 'package:flutter/widgets.dart';

/// Lets existing sections defer their headings to an editable diary chapter.
class HomeDiaryHeadingScope extends InheritedWidget {
  const HomeDiaryHeadingScope({
    super.key,
    this.title = '',
    required super.child,
  });
  final String title;

  static bool matches(BuildContext context, String title) {
    final chapter = context
        .dependOnInheritedWidgetOfExactType<HomeDiaryHeadingScope>();
    return chapter != null &&
        title.trim().isNotEmpty &&
        title.trim() == chapter.title.trim();
  }

  static bool hidesHeading(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeDiaryHeadingScope>() !=
      null;
  @override
  bool updateShouldNotify(HomeDiaryHeadingScope oldWidget) =>
      oldWidget.title != title;
}
