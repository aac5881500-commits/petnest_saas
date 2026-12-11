import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';
import 'package:petnest_saas/core/services/store_admin_queries.dart';
import 'package:petnest_saas/core/services/store_pickup_workflow.dart';
import 'package:petnest_saas/features/shop/pages/store/shop_store_order_detail_page.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_pickup_check_dialog.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_cancel_order_dialog.dart';

StoreOrderModel fixture({
  String status = 'ready_for_pickup',
  String payment = 'paid',
  String? ready = '2026-12-08T00:00:00Z',
  int quantity = 2,
}) => StoreOrderModel.fromMap(
  id: 'order-1',
  data: {
    'shopId': 'shop',
    'orderCode': 'SHOP-S000001',
    'status': status,
    'paymentStatus': payment,
    'totalAmount': 200,
    'customerName': '測試客人',
    'customerPhone': '0912345678',
    'createdAt': Timestamp.fromDate(DateTime.parse('2026-12-07T00:00:00Z')),
    if (ready != null)
      'readyForPickupAt': Timestamp.fromDate(DateTime.parse(ready)),
    'items': [
      {
        'productName': '主食罐',
        'quantity': quantity,
        'purchaseQuantity': quantity,
        'freeQuantity': 1,
        'fulfillmentQuantity': quantity + 1,
      },
    ],
  },
);

void main() {
  final now = DateTime.parse('2026-12-10T00:00:00Z');
  test('48 小時提示邊界，不以建立日推算缺少的取貨時間', () {
    expect(StorePickupWorkflow.needsAttention(fixture(), now: now), isTrue);
    expect(
      StorePickupWorkflow.needsAttention(
        fixture(ready: '2026-12-08T00:00:01Z'),
        now: now,
      ),
      isFalse,
    );
    expect(
      StorePickupWorkflow.needsAttention(fixture(ready: null), now: now),
      isFalse,
    );
    expect(
      StorePickupWorkflow.waitingLabel(fixture(ready: null), now: now),
      '取貨時間待確認',
    );
    expect(
      StorePickupWorkflow.needsAttention(
        fixture(status: 'completed'),
        now: now,
      ),
      isFalse,
    );
    expect(
      StorePickupWorkflow.needsAttention(
        fixture(ready: '2026-12-11T00:00:00Z'),
        now: now,
      ),
      isFalse,
    );
  });
  test('關注篩選及取貨最久排序依 readyForPickupAt', () {
    final old = fixture();
    final recent = fixture(ready: '2026-12-09T10:00:00Z');
    expect(
      StoreAdminOrderQuery.matches(old, status: 'pickupAttention', now: now),
      isTrue,
    );
    expect(
      StoreAdminOrderQuery.matches(recent, status: 'pickupAttention', now: now),
      isFalse,
    );
    expect(
      StoreAdminOrderQuery.sort([
        fixture(status: 'paid'),
        recent,
        old,
      ], 'pickupLongest').first.readyForPickupAt,
      old.readyForPickupAt,
    );
  });
  test('只容許已付款且可取貨及有商品的訂單進行核對', () {
    expect(StorePickupWorkflow.canComplete(fixture()), isTrue);
    expect(
      StorePickupWorkflow.canComplete(fixture(payment: 'unpaid')),
      isFalse,
    );
    expect(
      StorePickupWorkflow.canComplete(fixture(status: 'preparing')),
      isFalse,
    );
    expect(StorePickupWorkflow.canComplete(fixture(quantity: -1)), isFalse);
    expect(
      StorePickupWorkflow.taipeiTime(DateTime.parse('2026-12-09T16:30:00Z')),
      '2026/12/10 00:30',
    );
  });
  for (final width in [320.0, 1440.0]) {
    testWidgets('取貨核對在 $width 寬度需確認身分與含贈品數量', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      bool? accepted;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  accepted = await showDialog<bool>(
                    context: context,
                    builder: (_) => StorePickupCheckDialog(order: fixture()),
                  );
                },
                child: const Text('打開核對'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打開核對'));
      await tester.pumpAndSettle();
      FilledButton button() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '確認交付並完成取貨'),
      );
      expect(button().onPressed, isNull);
      expect(find.textContaining('實際交付 3 件'), findsOneWidget);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      expect(button().onPressed, isNull);
      await tester.tap(find.byType(Checkbox).last);
      await tester.pump();
      expect(button().onPressed, isNotNull);
      await tester.tap(find.text('確認交付並完成取貨'));
      await tester.pumpAndSettle();
      expect(accepted, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('已付款取消須填原因並確認退款另處理', (tester) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<String>(
                  context: context,
                  builder: (_) => StoreCancelOrderDialog(order: fixture()),
                );
              },
              child: const Text('打開取消'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打開取消'));
    await tester.pumpAndSettle();
    FilledButton button() =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, '確認取消'));
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  客人申請取消  ');
    await tester.pump();
    expect(button().onPressed, isNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('確認取消'));
    await tester.pumpAndSettle();
    expect(result, '客人申請取消');
  });
  testWidgets('訂單動作送出中停用其他操作，連點不重複呼叫', (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ShopStoreOrderDetailPage(
          shopId: 'shop',
          orderId: 'order-1',
          canManage: true,
          orderStream: Stream.value(fixture(status: 'paid')),
          runAction: (action, reason) {
            calls++;
            expect(action, 'start_preparing');
            return pending.future;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('開始備貨'), 400);
    await tester.tap(find.text('開始備貨'));
    await tester.pump();
    expect(calls, 1);
    final start = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '開始備貨'),
    );
    expect(start.onPressed, isNull);
    final cancel = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '取消訂單'),
    );
    expect(cancel.onPressed, isNull);
    pending.complete();
    await tester.pumpAndSettle();
    expect(calls, 1);
  });
  testWidgets('核對完成後只送出既有 complete 操作', (tester) async {
    final actions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ShopStoreOrderDetailPage(
          shopId: 'shop',
          orderId: 'order-1',
          canManage: true,
          orderStream: Stream.value(fixture()),
          runAction: (action, reason) async {
            actions.add(action);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('核對並完成取貨'), 400);
    await tester.tap(find.text('核對並完成取貨'));
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    await tester.tap(find.text('確認交付並完成取貨'));
    await tester.pumpAndSettle();
    expect(actions, ['complete']);
  });
  testWidgets('取消確認會將填寫原因傳給既有伺服器操作', (tester) async {
    final actions = <String>[];
    String? savedReason;
    await tester.pumpWidget(
      MaterialApp(
        home: ShopStoreOrderDetailPage(
          shopId: 'shop',
          orderId: 'order-1',
          canManage: true,
          orderStream: Stream.value(fixture()),
          runAction: (action, reason) async {
            actions.add(action);
            savedReason = reason;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('取消訂單'), 400);
    await tester.tap(find.text('取消訂單'));
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    await tester.enterText(find.byType(TextField), '現場確認後取消');
    await tester.pump();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('確認取消'));
    await tester.pumpAndSettle();
    expect(actions, ['cancel']);
    expect(savedReason, '現場確認後取消');
  });
}
