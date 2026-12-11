part of 'shop_dashboard_page.dart';

class _CatHotelTab extends StatelessWidget {
  const _CatHotelTab({
    required this.shopId,
    required this.shop,
    required this.isProfileComplete,
    required this.memberData,
    required this.daycareOn,
  });
  final String shopId;
  final Map<String, dynamic> shop;
  final bool isProfileComplete;
  final Map<String, dynamic>? memberData;
  final bool daycareOn;
  bool _can(String key) =>
      memberData?['role'] == ShopRoles.owner ||
      ShopService.instance.hasPermission(memberData, key);

  // 卡片與快速選單共用入口；只有卡片掛載即時統計元件。
  List<_DashboardSection> menuChildren(BuildContext context) {
    final canUseDeposit = ShopPlanService.canUseDepositSettings(shop);
    final canUsePolicy = ShopPlanService.canUsePolicySettings(shop);
    _MenuTile page(
      String id,
      String title,
      String subtitle,
      IconData icon,
      WidgetBuilder builder, {
      bool? enabled,
      Widget Function(BuildContext, VoidCallback)? tileBuilder,
    }) => _MenuTile(
      destinationId: id,
      title: title,
      subtitle: subtitle,
      icon: icon,
      enabled: enabled ?? isProfileComplete,
      pageBuilder: builder,
      tileBuilder: tileBuilder,
    );
    return [
      _DashboardSection(
        title: '今日營運',
        children: [
          if (_can(ShopPermissionKeys.manageBookings) ||
              _can(ShopPermissionKeys.manageDaycareBookings) ||
              _can(ShopPermissionKeys.manageRoomDashboard))
            page(
              _orderManagementId,
              '訂單管理',
              '查看待確認、付款與新留言',
              Icons.receipt_long,
              (_) => RoomDashboardPage(shopId: shopId),
              tileBuilder: (context, open) => _BookingManageTile(
                shopId: shopId,
                enabled: isProfileComplete,
                onTap: open,
              ),
            ),
          for (final child in _orderSubpages.entries)
            if (_can(ShopPermissionKeys.manageRoomDashboard) ||
                (child.value.$1 == OrderManagementView.today &&
                    (_can(ShopPermissionKeys.manageBookings) ||
                        _can(ShopPermissionKeys.manageDevices))))
              page(
                child.value.$1.destinationId,
                child.value.$2,
                '',
                child.value.$3,
                (_) => RoomDashboardPage(
                  shopId: shopId,
                  initialView: child.value.$1,
                ),
              ),
          if (_can(ShopPermissionKeys.manageChat) &&
              ShopChatService.isEnabled(shop) &&
              ShopAdminWorkspaceScope.maybeOf(context)?.canUseChat == true)
            _MenuTile(
              title: '店家聊天',
              subtitle: '與會員即時聯絡',
              icon: Icons.chat_bubble_outline,
              onTap: () => ShopChatEntry.open(
                context,
                shopId: shopId,
                toggleDesktop: false,
              ),
              tileBuilder: (context, open) {
                final unread = ShopAdminWorkspaceScope.maybeOf(
                  context,
                )?.unreadCount;
                Widget tile(int unreadTotal) => _MenuTile(
                  title: '店家聊天',
                  subtitle: unreadTotal > 0
                      ? '${ShopChatService.badgeLabel(unreadTotal)} 則未讀訊息'
                      : '與會員即時聯絡',
                  icon: Icons.chat_bubble_outline,
                  badgeCount: unreadTotal > 99 ? 99 : unreadTotal,
                  onTap: open,
                );
                return unread == null
                    ? tile(0)
                    : ValueListenableBuilder<int>(
                        valueListenable: unread,
                        builder: (context, unreadTotal, child) =>
                            tile(unreadTotal),
                      );
              },
            ),
        ],
      ),
      _DashboardSection(
        title: daycareOn ? '住宿／安親與房型設定' : '住宿與房型設定',
        children: [
          if (_can(ShopPermissionKeys.manageBookingSettings) ||
              _can(ShopPermissionKeys.manageRoomTypes) ||
              _can(ShopPermissionKeys.manageRooms))
            page(
              'ShopBookingSetupCenterPage',
              '住宿房型與預約',
              isProfileComplete ? '設定住宿房型、實體房間與預約開放規則' : '請先完成基本資料',
              Icons.home_work_outlined,
              (_) => ShopBookingSetupCenterPage(shopId: shopId),
            ),
          if (daycareOn && _can(ShopPermissionKeys.manageDaycareSettings))
            page(
              'ShopDaycareSettingsPage',
              '安親設定',
              isProfileComplete ? '時間、方案、加購、付款與入口卡片' : '請先完成基本資料',
              Icons.settings_suggest_outlined,
              (_) => ShopDaycareSettingsPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.manageBookingSettings) ||
              _can(ShopPermissionKeys.managePolicy))
            page(
              'ShopPreArrivalGuideSettingPage',
              daycareOn ? '入住／安親前準備' : '入住前準備',
              !isProfileComplete
                  ? '請先完成基本資料'
                  : daycareOn
                  ? '設定入住／安親前需要攜帶與注意的內容'
                  : '設定入住前需要攜帶與注意的內容',
              Icons.checklist_outlined,
              (_) => ShopPreArrivalGuideSettingPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.manageDevices))
            page(
              'ShopDevicePage',
              '設備管理',
              isProfileComplete ? '管理攝影機、溫度監控與房間設備' : '請先完成基本資料',
              Icons.sensors,
              (_) => ShopDevicePage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.manageDevices) ||
              ((FirebaseAuth.instance.currentUser?.uid ?? '').isNotEmpty &&
                  (shop['ownerUid'] ?? '').toString() ==
                      FirebaseAuth.instance.currentUser?.uid))
            page(
              'ShopCameraAccessPage',
              '攝影機分享申請',
              isProfileComplete ? '管理攝影機分享申請' : '請先完成基本資料',
              Icons.video_camera_front_outlined,
              (_) => ShopCameraAccessPage(shopId: shopId),
              tileBuilder: (context, open) => ShopCameraShareEntry(
                shopId: shopId,
                enabled: isProfileComplete,
                builder: (context, view) => _MenuTile(
                  title: '攝影機分享申請',
                  subtitle: isProfileComplete ? view.subtitle : '請先完成基本資料',
                  icon: Icons.video_camera_front_outlined,
                  enabled: isProfileComplete,
                  badgeCount: isProfileComplete ? view.badgeCount : 0,
                  onTap: open,
                ),
              ),
            ),
        ],
      ),
      _DashboardSection(
        title: '收費、優惠與加購',
        children: [
          if (_can(ShopPermissionKeys.manageAddons))
            page(
              'ShopAddonPage',
              '住宿加購 / 附加服務',
              isProfileComplete ? '設定時間加購、額外服務、價格與開關' : '請先完成基本資料',
              Icons.add_box,
              (_) => ShopAddonPage(shopId: shopId),
            ),
          if (_can(ShopPermissionKeys.managePaymentSettings))
            page(
              'ShopPaymentSettingPage',
              '收款、優惠與點數',
              !isProfileComplete
                  ? '請先完成基本資料'
                  : canUseDeposit
                  ? '設定訂金、付款、優惠券與會員點數制度'
                  : '升級方案解鎖',
              Icons.payments,
              (_) => ShopPaymentSettingPage(shopId: shopId),
              enabled: isProfileComplete && canUseDeposit,
            ),
          if (_can(ShopPermissionKeys.managePointRedemptions))
            page(
              'AdminPointRedemptionListPage',
              '商品領取／核銷',
              isProfileComplete ? '搜尋領取碼、查看待領取商品並完成交付' : '請先完成基本資料',
              Icons.inventory_2_outlined,
              (_) => AdminPointRedemptionListPage(shopId: shopId),
            ),
        ],
      ),
      _DashboardSection(
        title: '規則與紀錄',
        children: [
          page(
            'ShopPolicyPage',
            '入住規則與貓咪條件',
            isProfileComplete ? '設定入住條款、取消退款公告、貓咪條件與同意紀錄' : '請先完成基本資料',
            Icons.rule,
            (_) => ShopPolicyPage(
              shopId: shopId,
              canEdit: _can(ShopPermissionKeys.managePolicy) && canUsePolicy,
            ),
          ),
          if (_can(ShopPermissionKeys.manageBookingSettings))
            page(
              'ShopCustomFormSettingsPage',
              '自訂表單設定',
              isProfileComplete ? '設定新增寵物與送出訂單時要填寫的自訂問題' : '請先完成基本資料',
              Icons.edit_note_outlined,
              (_) => ShopCustomFormSettingsPage(shopId: shopId),
            ),
          page(
            'DailyCareSettingPage',
            '每日照護回報設定',
            isProfileComplete ? '設定每日回報、照護項目、照片與下載期限' : '請先完成基本資料',
            Icons.pets_outlined,
            (_) => DailyCareSettingPage(shopId: shopId),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sections = menuChildren(context);
    final mobile = MediaQuery.sizeOf(context).width < 700;
    final visibleSections = mobile
        ? sections
              .map(
                (section) => _DashboardSection(
                  title: section.title,
                  preferredColumns: section.preferredColumns,
                  compact: section.compact,
                  children: section.children
                      .where(
                        (entry) =>
                            entry is! _MenuTile ||
                            !_orderSubpages.containsKey(entry.destinationId),
                      )
                      .toList(),
                ),
              )
              .toList()
        : sections;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 1180 &&
            (_DashboardWorkspaceScope.maybeOf(context)?.enabled ?? false);
        if (!wide) {
          return _DashboardResponsiveBody(
            children: [const ShopFeatureTourEntry(), ...visibleSections],
          );
        }
        Widget section(int index, int columns) => _DashboardSection(
          title: sections[index].title,
          preferredColumns: columns,
          compact: true,
          children: sections[index].children
              .where(
                (entry) =>
                    entry is! _MenuTile ||
                    !_orderSubpages.containsKey(entry.destinationId),
              )
              .toList(),
        );
        Widget column(List<int> indexes) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final index in indexes.where(
              (i) => sections[i].children.isNotEmpty,
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: section(index, index == 1 ? 2 : 1),
              ),
          ],
        );
        final leftVisible =
            sections[1].children.isNotEmpty || sections[2].children.isNotEmpty;
        final rightVisible = sections[3].children.isNotEmpty;
        return _CatHotelWideScope(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: ListView(
                cacheExtent:
                    ShopFeatureTourScope.maybeOf(context)?.active == true
                    ? double.maxFinite
                    : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                children: [
                  const Text(
                    '貓咪旅店',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _DashboardLayout.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '日常營運與住宿設定',
                    style: TextStyle(
                      fontSize: 13,
                      color: _DashboardLayout.muted,
                    ),
                  ),
                  const ShopFeatureTourEntry(),
                  const SizedBox(height: 18),
                  if (sections[0].children.isNotEmpty) ...[
                    section(0, 3),
                    const SizedBox(height: 18),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (leftVisible)
                        Expanded(flex: 65, child: column([1, 2])),
                      if (leftVisible && rightVisible)
                        const SizedBox(width: 18),
                      if (rightVisible) Expanded(flex: 35, child: column([3])),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CatHotelWideScope extends InheritedWidget {
  const _CatHotelWideScope({required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CatHotelWideScope>() != null;
  @override
  bool updateShouldNotify(_CatHotelWideScope oldWidget) => false;
}

/// ===== 庫存管理分頁 =====
class _InventoryTab extends StatelessWidget {
  const _InventoryTab({
    required this.shopId,
    required this.isProfileComplete,
    required this.memberData,
  });

  final String shopId;
  final bool isProfileComplete;
  final Map<String, dynamic>? memberData;

  @override
  Widget build(BuildContext context) => InventoryManagementHub(
    shopId: shopId,
    isProfileComplete: isProfileComplete,
    memberData: memberData,
  );
}

/// ===== 表格統計分頁 =====
class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.shopId, required this.currentUserRole});

  final String shopId;
  final String? currentUserRole;

  bool get _isOwner => currentUserRole == ShopRoles.owner;

  @override
  Widget build(BuildContext context) {
    return _DashboardResponsiveBody(
      children: [
        _DashboardSection(
          title: '營運報表',
          children: [
            _MenuTile(
              title: '營運報表中心',
              subtitle: '營運總覽、日期、營收、房型、加購、會員與 Excel 匯出',
              icon: Icons.analytics,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ShopReportPage(shopId: shopId),
                  ),
                );
              },
            ),
            _MenuTile(
              title: '老闆專屬內容',
              subtitle: _isOwner ? '每月收入、員工薪資、營運支出與收支結餘' : '僅限老闆查看',
              icon: Icons.account_balance_wallet_outlined,
              onTap: () {
                if (!_isOwner) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('此報表僅限老闆查看')));
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ShopOwnerReportPage(shopId: shopId),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// ===== 未開發模組模板 =====

class _ShopPlanStatusCard extends StatelessWidget {
  const _ShopPlanStatusCard({required this.shopId});

  final String shopId;

  String _planName(String plan) {
    switch (plan) {
      case 'basic':
        return '專業版';

      case 'pro':
        return '旗艦版';

      case 'free':
        return '免費版';

      default:
        return '免費版';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final plan = (data['plan'] ?? 'free').toString();
        final status = (data['status'] ?? 'active').toString();
        final paidUntil = data['paidUntil'];

        var expireText = '尚未設定';
        if (paidUntil is Timestamp) {
          final date = paidUntil.toDate();
          expireText =
              '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
        }

        final now = DateTime.now();

        int? daysLeft;

        if (paidUntil is Timestamp) {
          daysLeft = paidUntil.toDate().difference(now).inDays;
        }

        Color color;
        String statusText;

        if (status == 'suspended') {
          color = Colors.red;
          statusText = '已停權';
        } else if (daysLeft != null && daysLeft < 0) {
          color = Colors.red;
          statusText = '已到期';
        } else if (daysLeft != null && daysLeft <= 7) {
          color = Colors.orange;
          statusText = '即將到期';
        } else {
          color = Colors.green;
          statusText = '正常使用';
        }

        final _DashboardMetrics metrics = _DashboardLayout.metrics(
          MediaQuery.sizeOf(context).width,
        );
        final bool phone = metrics.isPhone;
        final Widget iconBox = Container(
          width: phone ? 34 : (metrics.isDesktop ? 46 : 42),
          height: phone ? 34 : (metrics.isDesktop ? 46 : 42),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(phone ? 10 : 12),
          ),
          child: Icon(
            Icons.workspace_premium,
            color: color,
            size: phone ? 18 : (metrics.isDesktop ? 24 : 22),
          ),
        );
        final Widget statusChip = Container(
          padding: EdgeInsets.symmetric(
            horizontal: phone ? 8 : 10,
            vertical: phone ? 3 : 5,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: phone ? 11 : 13,
            ),
          ),
        );
        Widget metric(String label, Widget value) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: metrics.isDesktop ? 13 : 12,
                  color: _DashboardLayout.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              value,
            ],
          );
        }

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(
            _BasicInfoWideScope.of(context)
                ? 14
                : (phone ? 11 : (metrics.isDesktop ? 19 : 14)),
          ),
          decoration: _DashboardLayout.cardDecorationFor(metrics),
          child: phone
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        iconBox,
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '目前方案：${_planName(plan)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _DashboardLayout.ink,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        statusChip,
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          '到期：$expireText',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _DashboardLayout.muted,
                          ),
                        ),
                        Text(
                          daysLeft == null ? '剩餘：—' : '剩餘：$daysLeft 天',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _DashboardLayout.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    iconBox,
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '目前方案：${_planName(plan)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: metrics.isDesktop ? 19 : 17,
                          fontWeight: FontWeight.w700,
                          color: _DashboardLayout.ink,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: metric(
                        '到期時間',
                        Text(
                          expireText,
                          style: TextStyle(
                            fontSize: metrics.isDesktop ? 15 : 14,
                            fontWeight: FontWeight.w600,
                            color: _DashboardLayout.ink,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: metric(
                        '剩餘天數',
                        Text(
                          daysLeft == null ? '—' : '$daysLeft 天',
                          style: TextStyle(
                            fontSize: metrics.isDesktop ? 15 : 14,
                            fontWeight: FontWeight.w600,
                            color: _DashboardLayout.ink,
                          ),
                        ),
                      ),
                    ),
                    Expanded(flex: 2, child: metric('使用狀態', statusChip)),
                  ],
                ),
        );
      },
    );
  }
}
