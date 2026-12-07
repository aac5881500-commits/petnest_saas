import 'package:flutter/material.dart';
import '../../features/shop/pages/shop_task_center_page.dart';
import '../../features/shop/widgets/shop_dashboard_navigation.dart';

/// Shared shortcut to the single daily care workspace.
class ShopTaskCenterButton extends StatelessWidget {
  const ShopTaskCenterButton({super.key, required this.shopId});
  final String shopId;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '今日照護',
    icon: const Icon(Icons.checklist_rounded),
    onPressed: () async {
      final scope = ShopDashboardNavigationScope.maybeOf(context);
      if (scope != null) {
        await scope.openEntry('order-today-care');
        return;
      }
      if (!context.mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ShopTaskCenterPage(shopId: shopId),
        ),
      );
    },
  );
}
