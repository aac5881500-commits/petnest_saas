// 檔案名稱：lib/features/shop/pages/store/shop_store_order_list_page.dart
// 功能說明：後台商城訂單

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/store_admin_queries.dart';
import 'package:petnest_saas/core/constants/store_constants.dart';
import 'package:petnest_saas/core/models/store_order_model.dart';
import 'package:petnest_saas/core/services/store_order_service.dart';
import 'package:petnest_saas/features/shop/pages/store/shop_store_order_detail_page.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_empty_state.dart';
import 'package:petnest_saas/features/shop/widgets/store/store_order_card.dart';

class ShopStoreOrderListPage extends StatefulWidget {
  const ShopStoreOrderListPage({
    super.key,
    required this.shopId,
    required this.canManage,
    required this.canView,
  });

  final String shopId;
  final bool canManage;
  final bool canView;

  @override
  State<ShopStoreOrderListPage> createState() => _ShopStoreOrderListPageState();
}

class _ShopStoreOrderListPageState extends State<ShopStoreOrderListPage> {
  String _filter = 'all';
  String _keyword = '';
  int _days = 0;
  String _sort = 'newest';
  final _search = TextEditingController();
  late Stream<List<StoreOrderModel>> _orders;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    _orders = widget.canView
        ? StoreOrderService.instance.streamShopOrders(widget.shopId)
        : const Stream.empty();
  }

  @override
  void didUpdateWidget(covariant ShopStoreOrderListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shopId != oldWidget.shopId ||
        widget.canView != oldWidget.canView) {
      _orders = widget.canView
          ? StoreOrderService.instance.streamShopOrders(widget.shopId)
          : const Stream.empty();
      _search.clear();
      _keyword = '';
      _days = 0;
      _filter = 'all';
      _sort = 'newest';
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _search.clear();
    _keyword = '';
    _days = 0;
    _filter = 'all';
    _sort = 'newest';
  });

  @override
  Widget build(BuildContext context) {
    if (!widget.canView) {
      return const StoreEmptyState(
        title: '沒有權限查看商城訂單',
        subtitle: '請向店主申請查看或管理商城訂單權限。',
        icon: Icons.lock_outline,
      );
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _search,
            onChanged: (value) => setState(() => _keyword = value),
            decoration: InputDecoration(
              suffixIcon: _keyword.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '清除搜尋',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _search.clear();
                        _keyword = '';
                      }),
                    ),
              hintText: '搜尋訂單編號、客人、電話或商品',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              for (final days in [0, 1, 7, 30])
                ChoiceChip(
                  label: Text(
                    days == 0
                        ? '全部日期'
                        : days == 1
                        ? '今天'
                        : '近 $days 天',
                  ),
                  selected: _days == days,
                  onSelected: (_) => setState(() => _days = days),
                ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: <Widget>[
              _chip('全部', 'all'),
              _chip('待處理／取貨', 'actionable'),
              _chip('待付款', StoreConstants.statusPendingPayment),
              _chip('待處理', StoreConstants.statusPaid),
              _chip('待備貨', StoreConstants.statusPreparing),
              _chip('可取貨', StoreConstants.statusReadyForPickup),
              _chip('取貨滿 2 日', 'pickupAttention'),
              _chip('已完成', StoreConstants.statusCompleted),
              _chip('已取消', StoreConstants.statusCancelled),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  value: _sort,
                  isExpanded: true,
                  items: [
                    for (final item in const {
                      'newest': '最新訂單優先',
                      'oldest': '最早訂單優先',
                      'amountHigh': '金額高到低',
                      'pickupLongest': '待取貨最久優先',
                    }.entries)
                      DropdownMenuItem(
                        value: item.key,
                        child: Text(item.value),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                ),
              ),
              TextButton(
                onPressed:
                    _keyword.isNotEmpty ||
                        _days != 0 ||
                        _filter != 'all' ||
                        _sort != 'newest'
                    ? _reset
                    : null,
                child: const Text('重設條件'),
              ),
            ],
          ),
        ),
        if (_filter == 'pickupAttention')
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('標記可取貨滿 48 小時的訂單；僅供店內追蹤，不會自動取消或發送通知。'),
          ),
        Expanded(
          child: StreamBuilder<List<StoreOrderModel>>(
            key: ValueKey(widget.shopId),
            stream: _orders,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<List<StoreOrderModel>> snapshot,
                ) {
                  if (snapshot.hasError) {
                    return const StoreEmptyState(
                      title: '訂單讀取失敗',
                      subtitle: '請確認網路與訂單查看權限，再重新進入賣場。',
                      icon: Icons.cloud_off_outlined,
                    );
                  }
                  final List<StoreOrderModel> all =
                      snapshot.data ?? const <StoreOrderModel>[];
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      all.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (all.isEmpty) {
                    return const StoreEmptyState(
                      title: '目前沒有商城訂單',
                      subtitle: '客人下單後，會顯示訂單編號、付款與取貨狀態。',
                      icon: Icons.receipt_long_outlined,
                    );
                  }
                  final now = DateTime.now();
                  final List<StoreOrderModel> orders =
                      StoreAdminOrderQuery.sort(
                        all.where(
                          (order) => StoreAdminOrderQuery.matches(
                            order,
                            status: _filter,
                            keyword: _keyword,
                            days: _days,
                            now: now,
                          ),
                        ),
                        _sort,
                      );
                  if (orders.isEmpty) {
                    return StoreEmptyState(
                      actionLabel: '重設條件',
                      onAction: _reset,
                      title: '沒有符合條件的訂單',
                      subtitle: '請調整搜尋文字、日期或訂單狀態。',
                      icon: Icons.filter_alt_outlined,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final StoreOrderModel order = orders[index];
                      return StoreOrderCard(
                        order: order,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ShopStoreOrderDetailPage(
                                shopId: widget.shopId,
                                orderId: order.id,
                                canManage: widget.canManage,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}
