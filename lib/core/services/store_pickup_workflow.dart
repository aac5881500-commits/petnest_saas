import 'package:petnest_saas/core/constants/store_constants.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';

class StorePickupWorkflow {
  // 僅為後台關注提示，並非取貨期限，也不會自動取消或發送訊息。
  static const attentionAfter = Duration(hours: 48);
  static Duration? waiting(StoreOrderModel order, {DateTime? now}) {
    if (order.status != StoreConstants.statusReadyForPickup ||
        order.fulfillmentType != StoreConstants.fulfillmentPickup ||
        order.readyForPickupAt == null) {
      return null;
    }
    final elapsed = (now ?? DateTime.now()).difference(order.readyForPickupAt!);
    return elapsed.isNegative ? null : elapsed;
  }

  static bool needsAttention(StoreOrderModel order, {DateTime? now}) {
    final elapsed = waiting(order, now: now);
    return elapsed != null && elapsed >= attentionAfter;
  }

  static String waitingLabel(StoreOrderModel order, {DateTime? now}) {
    final elapsed = waiting(order, now: now);
    if (elapsed == null) return '取貨時間待確認';
    if (elapsed.inHours < 1) return '待取貨未滿 1 小時';
    if (elapsed.inDays < 1) return '待取貨 ${elapsed.inHours} 小時';
    return '待取貨 ${elapsed.inDays} 天 ${elapsed.inHours % 24} 小時';
  }

  static bool canComplete(StoreOrderModel order) =>
      order.status == StoreConstants.statusReadyForPickup &&
      order.isPaid &&
      order.fulfillmentType == StoreConstants.fulfillmentPickup &&
      order.items.isNotEmpty &&
      order.items.every((item) => item.snapshotFulfillmentQuantity > 0);

  static String taipeiTime(DateTime value) {
    final at = value.toUtc().add(const Duration(hours: 8));
    String two(int v) => v.toString().padLeft(2, '0');
    return '${at.year}/${two(at.month)}/${two(at.day)} ${two(at.hour)}:${two(at.minute)}';
  }
}
