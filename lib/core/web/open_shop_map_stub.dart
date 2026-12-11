import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/features/platform/models/public_map_shop.dart';

bool get openShopMapAvailable => false;

class OpenShopMapCanvas extends StatelessWidget {
  const OpenShopMapCanvas({
    super.key,
    required this.shops,
    required this.onSelect,
    this.selected,
    this.onPick,
    this.onReady,
    this.frameDocument,
    this.onFrameCreated,
  });
  final List<PublicMapShop> shops;
  final ValueChanged<String> onSelect;
  final String? selected;
  final ValueChanged<ShopMapLocation>? onPick;
  final VoidCallback? onReady;
  final String Function(String token)? frameDocument;
  @visibleForTesting
  final ValueChanged<Object>? onFrameCreated;
  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('請使用店家地址開啟外部地圖。'));
}
