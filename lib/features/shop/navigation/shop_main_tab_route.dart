import 'package:flutter/material.dart';

/// 底部導覽的主要分頁 route。只佔店家首頁上面的一層，不另開 Navigator。
class ShopMainTabRoute {
  const ShopMainTabRoute._();

  static const String prefix = 'shop-main-tab/';

  static String nameFor(String itemId) => '$prefix$itemId';

  static bool isTab(Route<dynamic> route) {
    final String name = route.settings.name ?? '';
    return name.startsWith(prefix);
  }

  /// A platform page opened from a shop tab goes directly back to that shop's home.
  static Future<void> openMember(
    BuildContext context,
    WidgetBuilder builder,
  ) async {
    final navigator = Navigator.of(context);
    final source = ModalRoute.of(context);
    final route = MaterialPageRoute<void>(builder: builder);
    if (source != null && isTab(source)) {
      await navigator.pushReplacement<void, void>(route);
    } else {
      await navigator.push<void>(route);
    }
  }

  static void popToShopHome(NavigatorState navigator) {
    navigator.popUntil((Route<dynamic> route) => !isTab(route));
  }
}
