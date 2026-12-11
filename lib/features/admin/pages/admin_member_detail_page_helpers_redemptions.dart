part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageRedemptions on AdminMemberDetailPage {
  /// 顯示指定會員的實體商品兌換紀錄。
  Widget _buildMemberRedemptions() {
    return StreamBuilder<List<PointRedemptionModel>>(
      stream: PointRedemptionService.instance.streamMemberRedemptions(
        shopId: shopId,
        userId: userId,
      ),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<PointRedemptionModel>> snapshot,
          ) {
            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Text(
                  '實體商品紀錄讀取失敗：${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final List<PointRedemptionModel> redemptions = snapshot.data!;

            if (redemptions.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 38,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text('此會員尚未兌換實體商品', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            final int pendingCount = redemptions
                .where(
                  (PointRedemptionModel item) =>
                      item.status == PointRedemptionStatus.pendingPickup,
                )
                .length;

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ExpansionTile(
                initiallyExpanded: false,
                leading: const Icon(Icons.inventory_2, color: Colors.brown),
                title: Text(
                  '共 ${redemptions.length} 筆兌換紀錄',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: Text(
                  pendingCount > 0 ? '目前有 $pendingCount 件待領取' : '目前沒有待領取商品',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: redemptions.map(_buildMemberRedemptionCard).toList(),
              ),
            );
          },
    );
  }

  /// 建立單筆實體商品兌換卡片。
  Widget _buildMemberRedemptionCard(PointRedemptionModel redemption) {
    final Color statusColor = _redemptionStatusColor(redemption.status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: redemption.rewardImageUrl.trim().isNotEmpty
                ? Image.network(
                    redemption.rewardImageUrl,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return _buildRedemptionImagePlaceholder();
                    },
                  )
                : _buildRedemptionImagePlaceholder(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        redemption.rewardName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _redemptionStatusText(redemption.status),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '扣除點數：${redemption.pointsCost} 點',
                  style: const TextStyle(
                    color: Colors.deepOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  '領取碼：${redemption.pickupCode}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '兌換時間：${_formatRedemptionTime(redemption.createdAt)}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                if (redemption.pickedUpAt != null)
                  Text(
                    '領取時間：'
                    '${_formatRedemptionTime(redemption.pickedUpAt!)}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                if (redemption.cancelledAt != null)
                  Text(
                    '取消時間：'
                    '${_formatRedemptionTime(redemption.cancelledAt!)}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRedemptionImagePlaceholder() {
    return Container(
      width: 64,
      height: 64,
      color: Colors.brown.shade50,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: Colors.brown,
        size: 30,
      ),
    );
  }

  String _redemptionStatusText(PointRedemptionStatus status) {
    switch (status) {
      case PointRedemptionStatus.pendingPickup:
        return '待領取';
      case PointRedemptionStatus.pickedUp:
        return '已領取';
      case PointRedemptionStatus.cancelled:
        return '已取消';
      case PointRedemptionStatus.expired:
        return '已過期';
    }
  }

  Color _redemptionStatusColor(PointRedemptionStatus status) {
    switch (status) {
      case PointRedemptionStatus.pendingPickup:
        return Colors.orange;
      case PointRedemptionStatus.pickedUp:
        return Colors.green;
      case PointRedemptionStatus.cancelled:
        return Colors.red;
      case PointRedemptionStatus.expired:
        return Colors.grey;
    }
  }

  String _formatRedemptionTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');

    return '${value.year}/${two(value.month)}/${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}';
  }
}
