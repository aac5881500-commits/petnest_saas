import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';
import 'package:petnest_saas/core/services/store_pickup_workflow.dart';

/// 核對清單只做操作確認；是否可完成仍由原伺服器狀態與員工權限檢查。
class StorePickupCheckDialog extends StatefulWidget {
  const StorePickupCheckDialog({super.key, required this.order});
  final StoreOrderModel order;
  @override
  State<StorePickupCheckDialog> createState() => _StorePickupCheckDialogState();
}

class _StorePickupCheckDialogState extends State<StorePickupCheckDialog> {
  final _checked = <int>{};
  bool _identity = false;
  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final allowed = StorePickupWorkflow.canComplete(order);
    final confirmed =
        allowed && _identity && _checked.length == order.items.length;
    return AlertDialog(
      title: const Text('核對取貨內容'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                order.orderCode,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '取貨人：${order.customerName.isEmpty ? '未提供姓名' : order.customerName}',
              ),
              Text(
                '電話：${order.customerPhone.isEmpty ? '未提供電話，請核對會員訂單' : order.customerPhone}',
              ),
              Text(
                '訂單金額 NT\$ ${order.totalAmount}・${order.isPaid ? '已付款' : '尚未確認付款'}',
              ),
              const SizedBox(height: 8),
              const Text('請現場核對客人出示的訂單，並逐項確認實際交付商品與贈品。'),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('已核對取貨人及訂單編號'),
                value: _identity,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: allowed
                    ? (value) => setState(() => _identity = value == true)
                    : null,
              ),
              for (var i = 0; i < order.items.length; i++)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(order.items[i].productName),
                  subtitle: Text(
                    '購買 ${order.items[i].snapshotPurchaseQuantity} 件・贈品 ${order.items[i].snapshotFreeQuantity} 件\n實際交付 ${order.items[i].snapshotFulfillmentQuantity} 件',
                  ),
                  value: _checked.contains(i),
                  onChanged: allowed
                      ? (value) => setState(() {
                          if (value == true) {
                            _checked.add(i);
                          } else {
                            _checked.remove(i);
                          }
                        })
                      : null,
                ),
              if (!allowed)
                const Text(
                  '目前狀態、付款或商品數量無法完成取貨，請返回確認最新訂單。',
                  style: TextStyle(color: Colors.red),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('返回訂單'),
        ),
        FilledButton(
          onPressed: confirmed ? () => Navigator.pop(context, true) : null,
          child: const Text('確認交付並完成取貨'),
        ),
      ],
    );
  }
}
