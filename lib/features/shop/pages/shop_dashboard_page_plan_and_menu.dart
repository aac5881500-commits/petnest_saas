part of 'shop_dashboard_page.dart';

class _BookingManageTile extends StatelessWidget {
  const _BookingManageTile({
    required this.shopId,
    required this.onTap,
    required this.enabled,
  });

  final String shopId;
  final VoidCallback onTap;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('shopId', isEqualTo: shopId)
          .where('status', whereIn: ['pending', 'payment_uploaded'])
          .snapshots(),
      builder: (context, snapshot) {
        int pendingCount = 0;
        int paymentUploadedCount = 0;
        int unreadMessageCount = 0;

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;

            final status = (data['status'] ?? '').toString();

            final depositStatus = (data['depositStatus'] ?? '').toString();

            final shopUnreadMessageCount =
                (data['shopUnreadMessageCount'] ?? 0) as int;

            unreadMessageCount += shopUnreadMessageCount;

            if (status == 'pending' || status == 'unpaid') {
              pendingCount++;
            }

            if (depositStatus == 'pending_review' &&
                status != 'completed' &&
                status != 'cancelled') {
              paymentUploadedCount++;
            }
          }
        }

        final totalCount =
            pendingCount + paymentUploadedCount + unreadMessageCount;

        return _MenuTile(
          title: '訂單管理',
          subtitle: enabled
              ? '待確認 $pendingCount 筆 ・ 已回傳付款 $paymentUploadedCount 筆 ・ 新留言 $unreadMessageCount 則'
              : '請先完成基本資料',
          icon: Icons.receipt_long,
          enabled: enabled,
          badgeCount: totalCount,
          onTap: onTap,
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.pageBuilder,
    this.destinationId,
    this.badgeSource,
    this.badgeSubtitle,
    this.badgeFilter,
    this.tileBuilder,
    this.enabled = true,
    this.badgeCount = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final WidgetBuilder? pageBuilder;
  final String? destinationId;
  final Stream<QuerySnapshot> Function()? badgeSource;
  final String Function(int)? badgeSubtitle;
  final bool Function(QueryDocumentSnapshot)? badgeFilter;
  final Widget Function(BuildContext, VoidCallback)? tileBuilder;
  void open(BuildContext context) {
    final inspection = _InspectionMenuScope.of(context);
    if (inspection != null) {
      inspection.onOpenEntry(destinationId ?? title);
      return;
    }
    if (!enabled && !InspectionOwnerContext.active) return;
    final tour = ShopFeatureTourScope.maybeOf(context);
    final scope = ShopDashboardNavigationScope.maybeOf(context);
    if (tour?.active == true &&
        tour?.current == destinationId &&
        scope != null) {
      scope.openEntry(destinationId!);
      return;
    }
    if (pageBuilder != null) {
      _openBasicInfoPage(context, destinationId!, pageBuilder!);
    } else {
      onTap?.call();
    }
  }

  final bool enabled;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final inspecting = _InspectionMenuScope.of(context) != null;
    if (!inspecting && tileBuilder != null) {
      return tileBuilder!(context, () => open(context));
    }
    if (!inspecting && badgeSource != null) {
      return StreamBuilder<QuerySnapshot>(
        stream: badgeSource!(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          final count = badgeFilter == null
              ? docs.length
              : docs.where(badgeFilter!).length;
          return _MenuTile(
            title: title,
            subtitle: badgeSubtitle!(count),
            icon: icon,
            enabled: enabled,
            badgeCount: count,
            onTap: onTap,
            pageBuilder: pageBuilder,
            destinationId: destinationId,
          );
        },
      );
    }
    final canOpen =
        inspecting ||
        InspectionOwnerContext.active ||
        enabled && (onTap != null || pageBuilder != null);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final wide =
        _BasicInfoWideScope.of(context) || _CatHotelWideScope.of(context);
    final _DashboardMetrics metrics = wide
        ? _DashboardLayout.tablet
        : _DashboardLayout.metrics(MediaQuery.sizeOf(context).width);
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: _DashboardLayout.cardDecorationFor(metrics),
          child: InkWell(
            onTap: canOpen ? () => open(context) : null,
            borderRadius: BorderRadius.circular(metrics.cardRadius),
            mouseCursor: canOpen
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            hoverColor: colors.primary.withValues(alpha: 0.04),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: metrics.tileMinHeight),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.tilePadH,
                  vertical: metrics.tilePadV,
                ),
                child: Row(
                  children: [
                    Container(
                      width: metrics.iconBox,
                      height: metrics.iconBox,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(metrics.iconRadius),
                      ),
                      child: Icon(
                        icon,
                        color: colors.primary,
                        size: metrics.iconSize,
                      ),
                    ),
                    SizedBox(width: metrics.iconTextGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: wide ? null : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: metrics.titleSize,
                              fontWeight: FontWeight.w700,
                              color: _DashboardLayout.ink,
                              height: metrics.titleHeight,
                            ),
                          ),
                          SizedBox(height: metrics.titleSubtitleGap),
                          Text(
                            subtitle,
                            maxLines: wide ? null : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: metrics.subtitleSize,
                              color: _DashboardLayout.muted,
                              height: metrics.subtitleHeight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (badgeCount > 0) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: metrics.badgeMin,
                          minHeight: metrics.badgeMin,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$badgeCount',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: metrics.badgeFont,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: metrics.chevronSize,
                      color: _DashboardLayout.muted.withValues(alpha: 0.9),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
