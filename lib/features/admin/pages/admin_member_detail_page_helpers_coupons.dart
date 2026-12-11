part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageCoupons on AdminMemberDetailPage {
  Future<void> _showIssueCouponDialog(BuildContext context) async {
    final List<CouponTemplateModel> templates = await CouponTemplateService
        .instance
        .getTemplates(shopId: shopId, enabledOnly: true);

    if (!context.mounted) {
      return;
    }

    if (templates.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('目前沒有可發放的優惠券模板，請先建立並啟用模板')));
      return;
    }

    CouponTemplateModel? selectedTemplate;
    final TextEditingController reasonController = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder:
              (
                BuildContext context,
                void Function(void Function()) setDialogState,
              ) {
                return AlertDialog(
                  title: const Text('發放優惠券'),
                  content: SizedBox(
                    width: 480,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '選擇優惠券模板',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),

                          DropdownButtonFormField<CouponTemplateModel>(
                            value: selectedTemplate,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: '請選擇優惠券',
                            ),
                            items: templates.map((
                              CouponTemplateModel template,
                            ) {
                              return DropdownMenuItem<CouponTemplateModel>(
                                value: template,
                                child: Text(
                                  template.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (CouponTemplateModel? value) {
                              setDialogState(() {
                                selectedTemplate = value;
                              });
                            },
                          ),

                          if (selectedTemplate != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.shade100,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedTemplate!.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (selectedTemplate!.description
                                      .trim()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(selectedTemplate!.description),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    selectedTemplate!.validDays > 0
                                        ? '有效期限：發放後 ${selectedTemplate!.validDays} 天'
                                        : '有效期限：永久有效',
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 16),

                          TextField(
                            controller: reasonController,
                            maxLength: 100,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: '發放原因',
                              hintText: '例如：客訴補償、熟客贈送',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('取消'),
                    ),
                    FilledButton(
                      onPressed: selectedTemplate == null
                          ? null
                          : () => Navigator.pop(dialogContext, true),
                      child: const Text('確認發放'),
                    ),
                  ],
                );
              },
        );
      },
    );

    if (confirmed != true || selectedTemplate == null) {
      reasonController.dispose();
      return;
    }

    try {
      await MemberCouponService.instance.issueManualCouponFromTemplate(
        template: selectedTemplate!,
        userId: userId,
        issuedReason: reasonController.text.trim(),
      );

      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已成功發放「${selectedTemplate!.name}」')),
      );
    } catch (error) {
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('優惠券發放失敗：$error'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildMemberCoupons() {
    return StreamBuilder<List<MemberCouponModel>>(
      stream: MemberCouponService.instance.streamMemberCoupons(
        shopId: shopId,
        userId: userId,
      ),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<MemberCouponModel>> snapshot,
          ) {
            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '優惠券讀取失敗：${snapshot.error}',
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

            final List<MemberCouponModel> coupons = snapshot.data!;

            if (coupons.isEmpty) {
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
                      Icons.confirmation_number_outlined,
                      size: 38,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text('此會員目前沒有優惠券', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ExpansionTile(
                initiallyExpanded: false,
                leading: const Icon(
                  Icons.confirmation_number,
                  color: Colors.deepOrange,
                ),
                title: Text(
                  '共 ${coupons.length} 張優惠券',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: coupons.map((MemberCouponModel coupon) {
                  return _buildMemberCouponCard(context, coupon);
                }).toList(),
              ),
            );
          },
    );
  }

  Widget _buildMemberCouponCard(
    BuildContext context,
    MemberCouponModel coupon,
  ) {
    final Color statusColor = _memberCouponStatusColor(coupon.status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  coupon.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _memberCouponStatusText(coupon.status),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            _memberCouponBenefitText(coupon),
            style: TextStyle(
              color: Colors.grey.shade800,
              fontWeight: FontWeight.bold,
            ),
          ),

          if (coupon.description.trim().isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(coupon.description.trim()),
          ],

          const SizedBox(height: 8),

          Text(
            '使用次數：${coupon.usedCount} / ${coupon.usageLimit}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),

          Text(
            coupon.expireAt == null
                ? '有效期限：永久有效'
                : '有效期限：${_formatCouponDate(coupon.expireAt!)}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),

          if (coupon.issuedReason.trim().isNotEmpty)
            Text(
              '發放原因：${coupon.issuedReason.trim()}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          if (coupon.status == MemberCouponStatus.available &&
              coupon.usedCount == 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _confirmRevokeCoupon(context, coupon),
                icon: const Icon(Icons.block, size: 18),
                label: const Text('撤銷優惠券'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmRevokeCoupon(
    BuildContext context,
    MemberCouponModel coupon,
  ) async {
    final TextEditingController reasonController = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('撤銷優惠券'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '確定要撤銷「${coupon.name}」嗎？',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                '撤銷後會員將無法再使用，但優惠券紀錄仍會保留。',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: reasonController,
                maxLength: 100,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '撤銷原因',
                  hintText: '例如：重複發放、發放錯誤',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('確認撤銷'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      reasonController.dispose();
      return;
    }

    try {
      await MemberCouponService.instance.revokeCoupon(
        shopId: shopId,
        couponId: coupon.id,
        reason: reasonController.text.trim(),
      );

      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('已撤銷「${coupon.name}」')));
    } catch (error) {
      reasonController.dispose();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('撤銷失敗：$error'), backgroundColor: Colors.red),
      );
    }
  }

  String _memberCouponStatusText(MemberCouponStatus status) {
    switch (status) {
      case MemberCouponStatus.available:
        return '可使用';

      case MemberCouponStatus.reserved:
        return '訂單使用中';

      case MemberCouponStatus.used:
        return '已使用';

      case MemberCouponStatus.expired:
        return '已過期';

      case MemberCouponStatus.revoked:
        return '已撤銷';
    }
  }

  Color _memberCouponStatusColor(MemberCouponStatus status) {
    switch (status) {
      case MemberCouponStatus.available:
        return Colors.green;

      case MemberCouponStatus.reserved:
        return Colors.orange;

      case MemberCouponStatus.used:
        return Colors.blueGrey;

      case MemberCouponStatus.expired:
        return Colors.grey;

      case MemberCouponStatus.revoked:
        return Colors.red;
    }
  }

  String _memberCouponBenefitText(MemberCouponModel coupon) {
    switch (coupon.type) {
      case MemberCouponType.fixedAmount:
        return '固定折抵 NT\$${coupon.discountValue.toInt()}';

      case MemberCouponType.percent:
        final num payablePercent = 100 - coupon.discountValue;
        return '折抵 ${coupon.discountValue}%（約 ${payablePercent}% 付款）';

      case MemberCouponType.freeStay:
        return '免費住宿 ${coupon.freeStayNights} 晚';

      case MemberCouponType.freeService:
        if (coupon.serviceName.trim().isNotEmpty) {
          return '免費服務：${coupon.serviceName.trim()}';
        }

        return '免費指定服務';
    }
  }

  String _formatCouponDate(DateTime value) {
    final String year = value.year.toString();
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');

    return '$year/$month/$day';
  }
}
