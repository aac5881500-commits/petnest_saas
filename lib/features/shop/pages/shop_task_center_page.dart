import 'package:flutter/material.dart';
import '../../room/pages/room_dashboard_page.dart';

/// Compatibility destination for existing task entry points.
class ShopTaskCenterPage extends StatelessWidget {
  const ShopTaskCenterPage({super.key, required this.shopId});
  final String shopId;

  @override
  Widget build(BuildContext context) =>
      RoomDashboardPage(shopId: shopId, initialView: OrderManagementView.today);
}
