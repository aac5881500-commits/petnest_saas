part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPagePoints on AdminMemberDetailPage {
  /// 會員點數管理區塊。
  ///
  /// APP 會員直接顯示點數。
  /// 手動會員尚未擁有點數帳戶時，不會自動建立 0 點資料。
  Widget _buildMemberPointSection() {
    final DocumentReference<Map<String, dynamic>> memberReference =
        FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .collection('members')
            .doc(userId);

    final DocumentReference<Map<String, dynamic>> pointReference =
        FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .collection('member_points')
            .doc(userId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: memberReference.snapshots(),
      builder: (context, memberSnapshot) {
        if (memberSnapshot.hasError) {
          return Text('會員資料讀取失敗：${memberSnapshot.error}');
        }

        if (!memberSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final Map<String, dynamic> memberData =
            memberSnapshot.data?.data() ?? <String, dynamic>{};

        final bool isManualMember = memberData['source']?.toString() == 'admin';

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: pointReference.snapshots(),
          builder: (context, pointSnapshot) {
            if (pointSnapshot.hasError) {
              return Text('會員點數讀取失敗：${pointSnapshot.error}');
            }

            if (!pointSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final bool pointAccountExists =
                pointSnapshot.data?.exists == true &&
                pointSnapshot.data?.data() != null;

            final Map<String, dynamic>? pointData = pointSnapshot.data?.data();

            final MemberPointModel memberPoint =
                pointAccountExists && pointData != null
                ? MemberPointModel.fromMap(
                    shopId: shopId,
                    userId: userId,
                    data: pointData,
                  )
                : MemberPointModel.empty(shopId: shopId, userId: userId);

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminMemberDirectoryStyle.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.pets,
                        color: AdminMemberDirectoryStyle.primary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        '會員點數',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (isManualMember && !pointAccountExists) ...[
                    Text(
                      '此為手動建立會員，目前尚未建立點數帳戶。',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '店主第一次補發點數時，系統才會建立點數帳戶。',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _showAddPointsDialog(context),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('首次補發點數'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminMemberDirectoryStyle.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Text(
                          '${memberPoint.currentPoints}',
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: AdminMemberDirectoryStyle.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          '點',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '累積獲得 ${memberPoint.totalEarnedPoints} 點・'
                      '已使用 ${memberPoint.totalUsedPoints} 點',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showAddPointsDialog(context),
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text(
                              '增加點數',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.green,
                              side: const BorderSide(color: Colors.green),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: memberPoint.currentPoints <= 0
                                ? null
                                : () => _showDeductPointsDialog(
                                    context,
                                    currentPoints: memberPoint.currentPoints,
                                  ),
                            icon: const Icon(Icons.remove_circle_outline),
                            label: const Text(
                              '扣除點數',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 顯示此會員的點數異動流水。
  Widget _buildMemberPointLogs() {
    return StreamBuilder<List<MemberPointLogModel>>(
      stream: MemberPointService.instance.streamMemberPointLogs(
        shopId: shopId,
        userId: userId,
      ),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<MemberPointLogModel>> snapshot,
          ) {
            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Text(
                  '點數紀錄讀取失敗：${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final List<MemberPointLogModel> logs = snapshot.data!;

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminMemberDirectoryStyle.line),
              ),
              child: ExpansionTile(
                initiallyExpanded: false,
                leading: const Icon(
                  Icons.history,
                  color: AdminMemberDirectoryStyle.primary,
                ),
                title: const Text(
                  '點數流水',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                subtitle: Text(
                  logs.isEmpty ? '目前沒有點數紀錄' : '共 ${logs.length} 筆紀錄',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  if (logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        '目前沒有點數紀錄',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    for (int index = 0; index < logs.length; index++) ...[
                      _buildMemberPointLogCard(logs[index]),
                      if (index != logs.length - 1) const Divider(height: 1),
                    ],
                ],
              ),
            );
          },
    );
  }

  /// 建立單筆會員點數流水。
  Widget _buildMemberPointLogCard(MemberPointLogModel log) {
    final bool isIncrease = log.points > 0;
    final Color pointColor = isIncrease ? Colors.green : Colors.red;
    final IconData pointIcon = isIncrease
        ? Icons.add_circle_outline
        : Icons.remove_circle_outline;

    final String pointText = isIncrease ? '+${log.points}' : '${log.points}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: pointColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(pointIcon, color: pointColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.reason.trim().isEmpty
                      ? log.type.label
                      : log.reason.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  log.type.label,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '異動前 ${log.balanceBefore} 點 → '
                  '異動後 ${log.balanceAfter} 點',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatPointLogTime(log.createdAt),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$pointText 點',
            style: TextStyle(
              color: pointColor,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  /// 顯示店主手動增加會員點數視窗。
  Future<void> _showAddPointsDialog(BuildContext context) async {
    final TextEditingController pointsController = TextEditingController();
    final TextEditingController reasonController = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.add_circle_outline, color: Colors.green),
              SizedBox(width: 8),
              Text('增加會員點數'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pointsController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: '增加點數',
                    hintText: '例如：100',
                    prefixIcon: Icon(Icons.pets),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: reasonController,
                  maxLength: 100,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '增加原因',
                    hintText: '例如：熟客贈點、活動補發、客訴補償',
                    prefixIcon: Icon(Icons.edit_note),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('確認增加'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      pointsController.dispose();
      reasonController.dispose();
      return;
    }

    final int? points = int.tryParse(pointsController.text.trim());
    final String reason = reasonController.text.trim();

    if (points == null || points <= 0) {
      pointsController.dispose();
      reasonController.dispose();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('請輸入大於 0 的點數'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (reason.isEmpty) {
      pointsController.dispose();
      reasonController.dispose();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('請輸入增加點數原因'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      await MemberPointService.instance.addPoints(
        shopId: shopId,
        userId: userId,
        points: points,
        reason: reason,
      );

      pointsController.dispose();
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已增加 $points 點'), backgroundColor: Colors.green),
      );
    } catch (error) {
      pointsController.dispose();
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('增加點數失敗：$error'), backgroundColor: Colors.red),
      );
    }
  }

  /// 顯示店主手動扣除會員點數視窗。
  Future<void> _showDeductPointsDialog(
    BuildContext context, {
    required int currentPoints,
  }) async {
    final TextEditingController pointsController = TextEditingController();
    final TextEditingController reasonController = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.remove_circle_outline, color: Colors.red),
              SizedBox(width: 8),
              Text('扣除會員點數'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '目前點數：$currentPoints 點',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: pointsController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: '扣除點數',
                    hintText: '例如：10',
                    prefixIcon: Icon(Icons.pets),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: reasonController,
                  maxLength: 100,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '扣除原因',
                    hintText: '例如：誤發更正、現場兌換、人工調整',
                    prefixIcon: Icon(Icons.edit_note),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('確認扣除'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      pointsController.dispose();
      reasonController.dispose();
      return;
    }

    final int? points = int.tryParse(pointsController.text.trim());
    final String reason = reasonController.text.trim();

    if (points == null || points <= 0) {
      pointsController.dispose();
      reasonController.dispose();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('請輸入大於 0 的點數'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (points > currentPoints) {
      pointsController.dispose();
      reasonController.dispose();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('扣除點數不能超過目前的 $currentPoints 點'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (reason.isEmpty) {
      pointsController.dispose();
      reasonController.dispose();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('請輸入扣除點數原因'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      await MemberPointService.instance.deductPoints(
        shopId: shopId,
        userId: userId,
        points: points,
        reason: reason,
      );

      pointsController.dispose();
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已扣除 $points 點'), backgroundColor: Colors.green),
      );
    } catch (error) {
      pointsController.dispose();
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('扣除點數失敗：$error'), backgroundColor: Colors.red),
      );
    }
  }
}
