part of 'room_dashboard_page.dart';

extension _RoomDashboardPageWorkspace on _RoomDashboardPageState {
  Widget _buildSplitContent(BuildContext context) {
    if (_loadingPermission) {
      return const HotelAdminScaffold(
        wide: true,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_hasPermission &&
        !_canOpenOrders &&
        !_canManageCameras &&
        !_canFillDailyCare) {
      return HotelAdminScaffold(
        wide: true,
        appBar: AppBar(title: const Text('權限限制')),
        body: const Center(child: Text('你沒有房務管理權限')),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final mobile =
            constraints.maxWidth < _RoomDashboardPageState._desktopMin;
        final mobileViews = <OrderManagementView>[
          if (_canOpenOrders) OrderManagementView.orders,
          OrderManagementView.today,
          if (_hasPermission) ...[
            OrderManagementView.rooms,
            OrderManagementView.reports,
          ],
        ];
        final view =
            (!_hasPermission && _deskView != OrderManagementView.today) ||
                (_deskView == OrderManagementView.orders && !_canOpenOrders)
            ? (_canOpenOrders
                  ? OrderManagementView.orders
                  : OrderManagementView.rooms)
            : _deskView;
        return StreamBuilder<DailyCareReportCenterSnapshot>(
          stream: !_hasPermission
              ? null
              : DailyCareReportCenterService.instance.streamToday(
                  shopId: widget.shopId,
                  canOperate: true,
                ),
          builder:
              (
                BuildContext context,
                AsyncSnapshot<DailyCareReportCenterSnapshot> reportSnap,
              ) {
                if (reportSnap.hasData &&
                    reportSnap.data != null &&
                    !reportSnap.data!.hasError) {
                  _lastReport = reportSnap.data;
                }
                return HotelAdminScaffold(
                  wide: true,
                  backgroundColor: const Color(0xFFF6F7F9),
                  appBar: AppBar(
                    titleSpacing: 0,
                    title: Text(
                      mobile
                          ? '訂單管理'
                          : switch (view) {
                              OrderManagementView.today => '今日照護',
                              OrderManagementView.orders => '訂單管理',
                              OrderManagementView.rooms => '房況',
                              OrderManagementView.reports => '回報',
                            },
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    bottom: mobile
                        ? MobileOrderManagementTabs(
                            views: mobileViews,
                            selected: view,
                            onSelected: _openOrderManagementView,
                          )
                        : null,
                    actions: <Widget>[
                      if (_activeShiftTask != null)
                        IconButton(
                          tooltip: _workPaneCollapsed ? '展開左側工作台' : '收合左側工作台',
                          onPressed: () => _updateSplitState(() {
                            _workPaneCollapsed = !_workPaneCollapsed;
                          }),
                          icon: Icon(
                            _workPaneCollapsed
                                ? Icons.keyboard_double_arrow_right
                                : Icons.keyboard_double_arrow_left,
                          ),
                        ),
                      if (view != OrderManagementView.today &&
                          !(ShopDashboardNavigationScope.maybeOf(
                                context,
                              )?.desktop ??
                              false))
                        ShopTaskCenterButton(shopId: widget.shopId),
                      if (_hasPermission && view == OrderManagementView.today)
                        WorkbenchSettingsMenu(
                          selected: _layout,
                          enabled: _busyKeys.isEmpty,
                          onChanged: _chooseLayout,
                          onHousekeeping: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => HousekeepingSettingPage(
                                shopId: widget.shopId,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  body: CareReportWorkspace(
                    open: _openCareReportResult,
                    child: _reportTarget != null
                        ? CareReportResultPage(
                            key: ValueKey(_reportTarget),
                            target: _reportTarget!,
                            onBack: _closeCareReportResult,
                            backLabel: view == OrderManagementView.today
                                ? '返回今日照護'
                                : view == OrderManagementView.reports
                                ? '返回回報清單'
                                : '返回訂單',
                          )
                        : _withOrderPane(
                            view == OrderManagementView.orders
                                ? AdminBookingListPage(
                                    shopId: widget.shopId,
                                    canManageStay: _canManageCare,
                                    canManageDaycare: _canManageDaycare,
                                    selectedOrderId: _openBooking?.id,
                                    onOpenOrder: (id, data) => _showOrder(
                                      id,
                                      data: data,
                                      section:
                                          data['status'] == 'checked_out' ||
                                              data['depositStatus'] ==
                                                  'pending_review'
                                          ? 2
                                          : 0,
                                    ),
                                  )
                                : !_hasPermission &&
                                      view == OrderManagementView.today
                                ? SingleChildScrollView(
                                    child: ShopTaskCenterPanel(
                                      shopId: widget.shopId,
                                      canViewBookings: _canManageCare,
                                      canFillDailyCare: _canFillDailyCare,
                                      canManageDevices: _canManageCameras,
                                      showViewAll: false,
                                      closeBeforeOpen: false,
                                      onOpenCamera: (item) =>
                                          openShopCameraAccessRequest(
                                            context,
                                            item,
                                          ),
                                    ),
                                  )
                                : StreamBuilder<List<Map<String, dynamic>>>(
                                    key: ValueKey<int>(_streamRetry),
                                    stream: ShopService.instance.streamRooms(
                                      widget.shopId,
                                    ),
                                    builder:
                                        (
                                          BuildContext context,
                                          AsyncSnapshot<
                                            List<Map<String, dynamic>>
                                          >
                                          roomSnap,
                                        ) {
                                          if (roomSnap.hasError) {
                                            return _errorPane(
                                              '房間資料讀取失敗',
                                              roomSnap.error,
                                            );
                                          }
                                          if (!roomSnap.hasData) {
                                            return const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            );
                                          }
                                          final List<Map<String, dynamic>>
                                          rooms =
                                              List<Map<String, dynamic>>.from(
                                                roomSnap.data!,
                                              )..sort(_compareRooms);
                                          return StreamBuilder<QuerySnapshot>(
                                            stream: FirebaseFirestore.instance
                                                .collection('bookings')
                                                .where(
                                                  'shopId',
                                                  isEqualTo: widget.shopId,
                                                )
                                                .where(
                                                  'status',
                                                  whereIn: <String>[
                                                    'pending',
                                                    'confirmed',
                                                    'checked_in',
                                                    'checked_out',
                                                    'completed',
                                                  ],
                                                )
                                                .snapshots(),
                                            builder:
                                                (
                                                  BuildContext context,
                                                  AsyncSnapshot<QuerySnapshot>
                                                  bookingSnap,
                                                ) {
                                                  if (bookingSnap.hasError) {
                                                    return _errorPane(
                                                      '訂單資料讀取失敗',
                                                      bookingSnap.error,
                                                    );
                                                  }
                                                  if (!bookingSnap.hasData) {
                                                    return const Center(
                                                      child:
                                                          CircularProgressIndicator(),
                                                    );
                                                  }
                                                  return StreamBuilder<
                                                    QuerySnapshot
                                                  >(
                                                    stream: ShopService.instance
                                                        .roomCalendarRef(
                                                          widget.shopId,
                                                        )
                                                        .snapshots(),
                                                    builder:
                                                        (
                                                          BuildContext context,
                                                          AsyncSnapshot<
                                                            QuerySnapshot
                                                          >
                                                          calendarSnap,
                                                        ) {
                                                          if (calendarSnap
                                                              .hasError) {
                                                            return _errorPane(
                                                              '房況日曆讀取失敗',
                                                              calendarSnap
                                                                  .error,
                                                            );
                                                          }
                                                          if (!calendarSnap
                                                              .hasData) {
                                                            return const Center(
                                                              child:
                                                                  CircularProgressIndicator(),
                                                            );
                                                          }
                                                          return StreamBuilder<
                                                            QuerySnapshot<
                                                              Map<
                                                                String,
                                                                dynamic
                                                              >
                                                            >
                                                          >(
                                                            stream: FirebaseFirestore
                                                                .instance
                                                                .collection(
                                                                  'shops',
                                                                )
                                                                .doc(
                                                                  widget.shopId,
                                                                )
                                                                .collection(
                                                                  'room_occupancies',
                                                                )
                                                                .where(
                                                                  'status',
                                                                  isEqualTo:
                                                                      'active',
                                                                )
                                                                .snapshots(),
                                                            builder:
                                                                (
                                                                  BuildContext
                                                                  context,
                                                                  AsyncSnapshot<
                                                                    QuerySnapshot<
                                                                      Map<
                                                                        String,
                                                                        dynamic
                                                                      >
                                                                    >
                                                                  >
                                                                  occupancySnap,
                                                                ) {
                                                                  if (occupancySnap
                                                                      .hasError) {
                                                                    return _errorPane(
                                                                      '房間占用讀取失敗',
                                                                      occupancySnap
                                                                          .error,
                                                                    );
                                                                  }
                                                                  if (!occupancySnap
                                                                      .hasData) {
                                                                    return const Center(
                                                                      child:
                                                                          CircularProgressIndicator(),
                                                                    );
                                                                  }
                                                                  return LayoutBuilder(
                                                                    builder:
                                                                        (
                                                                          context,
                                                                          roomBounds,
                                                                        ) => _workspace(
                                                                          desktop:
                                                                              roomBounds.maxWidth >=
                                                                              _RoomDashboardPageState._desktopMin,
                                                                          rooms:
                                                                              rooms,
                                                                          bookings: bookingSnap
                                                                              .data!
                                                                              .docs,
                                                                          calendarDocs: calendarSnap
                                                                              .data!
                                                                              .docs,
                                                                          occupancies: occupancySnap
                                                                              .data!
                                                                              .docs
                                                                              .map(
                                                                                (
                                                                                  QueryDocumentSnapshot<
                                                                                    Map<
                                                                                      String,
                                                                                      dynamic
                                                                                    >
                                                                                  >
                                                                                  doc,
                                                                                ) => doc.data(),
                                                                              )
                                                                              .toList(),
                                                                          report:
                                                                              _lastReport,
                                                                        ),
                                                                  );
                                                                },
                                                          );
                                                        },
                                                  );
                                                },
                                          );
                                        },
                                  ),
                          ),
                  ),
                );
              },
        );
      },
    );
  }

  Widget _workspaceContent({
    required bool desktop,
    required List<Map<String, dynamic>> rooms,
    required List<QueryDocumentSnapshot> bookings,
    required List<QueryDocumentSnapshot> calendarDocs,
    required List<Map<String, dynamic>> occupancies,
    required DailyCareReportCenterSnapshot? report,
  }) {
    final bool reportsOn = report?.settingEnabled == true;
    final Map<String, String> calendarStatus = <String, String>{};
    for (final QueryDocumentSnapshot doc in calendarDocs) {
      final Object? raw = doc.data();
      if (raw is! Map) {
        continue;
      }
      final Map<String, dynamic> data = Map<String, dynamic>.from(raw);
      final String roomId = (data['roomId'] ?? '').toString();
      final String date = (data['date'] ?? '').toString();
      if (roomId.isEmpty || date.isEmpty) {
        continue;
      }
      calendarStatus['$roomId|$date'] = (data['status'] ?? '').toString();
    }
    final List<_DashRoom> allRows = rooms
        .map(
          (Map<String, dynamic> room) => _buildRow(
            room: room,
            bookings: bookings,
            occupancies: occupancies,
            calendarStatus: calendarStatus,
            report: report,
          ),
        )
        .toList();
    final List<String> typeNames =
        rooms
            .map((Map<String, dynamic> room) {
              final String name = (room['roomTypeName'] ?? '')
                  .toString()
                  .trim();
              return name.isEmpty ? '未分類' : name;
            })
            .toSet()
            .toList()
          ..sort(naturalCompare);
    final String typeFilter =
        _selectedRoomTypeFilter == '__all__' ||
            typeNames.contains(_selectedRoomTypeFilter)
        ? _selectedRoomTypeFilter
        : '__all__';
    final List<_DashRoom> filtered = allRows.where((_DashRoom row) {
      if (typeFilter != '__all__' && row.typeName != typeFilter) {
        return false;
      }
      return roomOverviewMatches(
        filter: _quickFilter,
        status: row.presentation,
        needsAction: row.needsAction(reportsOn: reportsOn),
        query: _roomQuery,
        name: row.name,
        type: row.typeName,
        pets: _petNames(row.booking),
      );
    }).toList();
    final int emptyCount = _count(allRows, DaycareOccupancyService.vacantLabel);
    final int disabledCount = _count(
      allRows,
      DaycareOccupancyService.disabledLabel,
    );
    final int usingCount = allRows
        .where(
          (_DashRoom row) => RoomStatusPresentation.isInUseLabel(row.label),
        )
        .length;
    final int checkedInCount = allRows.where((_DashRoom row) {
      return (row.booking?['status'] ?? '').toString() == 'checked_in';
    }).length;
    final int cleaningCount = _count(
      allRows,
      DaycareOccupancyService.cleaningLabel,
    );
    final int closedCount = _count(
      allRows,
      DaycareOccupancyService.closedLabel,
    );
    final int blockedCount = _count(
      allRows,
      DaycareOccupancyService.maintenanceLabel,
    );
    final int pendingHousekeeping = allRows
        .where(
          (_DashRoom row) =>
              RoomStatusPresentation.countsAsHousekeepingTodo(row.presentation),
        )
        .length;
    final int pendingReports = reportsOn ? (report?.pendingCount ?? 0) : 0;

    if (_deskView == OrderManagementView.today ||
        (_layout != WorkbenchView.original &&
            _deskView == OrderManagementView.rooms)) {
      return _alternativeOverview(
        rows: filtered,
        allRows: allRows,
        rooms: rooms,
        bookings: bookings,
        occupancies: occupancies,
        calendarStatus: calendarStatus,
        report: report,
        typeNames: typeNames,
        typeFilter: typeFilter,
      );
    }

    if (_deskView == OrderManagementView.reports) {
      return Column(
        children: <Widget>[
          Expanded(
            child: DailyCareReportCenterPage(
              shopId: widget.shopId,
              canOperate: true,
              embedded: true,
            ),
          ),
        ],
      );
    }

    if (!reportsOn) {
      return _roomsOverview(
        desktop: desktop,
        rooms: rooms,
        filtered: filtered,
        allRows: allRows,
        bookings: bookings,
        occupancies: occupancies,
        calendarStatus: calendarStatus,
        typeNames: typeNames,
        typeFilter: typeFilter,
        emptyCount: emptyCount,
        disabledCount: disabledCount,
        usingCount: usingCount,
        cleaningCount: cleaningCount,
        closedCount: closedCount,
        blockedCount: blockedCount,
        reportsOn: false,
        splitSelect: false,
      );
    }

    final Widget stats = _opsStats(
      desktop: desktop,
      checkedInCount: checkedInCount,
      cleaningCount: cleaningCount,
      pendingHousekeeping: pendingHousekeeping,
      pendingReports: pendingReports,
      onPendingHousekeeping: pendingHousekeeping == 0
          ? null
          : () {
              _roomSearch.clear();
              _updateSplitState(() {
                _deskView = OrderManagementView.rooms;
                _roomQuery = '';
                _collapsedTypes.clear();
                _quickFilter = RoomOverviewFilter.housekeeping;
                _selectedRoomTypeFilter = '__all__';
              });
            },
    );

    return _roomsOverview(
      stats: stats,
      desktop: desktop,
      rooms: rooms,
      filtered: filtered,
      allRows: allRows,
      bookings: bookings,
      occupancies: occupancies,
      calendarStatus: calendarStatus,
      typeNames: typeNames,
      typeFilter: typeFilter,
      emptyCount: emptyCount,
      disabledCount: disabledCount,
      usingCount: usingCount,
      cleaningCount: cleaningCount,
      closedCount: closedCount,
      blockedCount: blockedCount,
      reportsOn: true,
      splitSelect: false,
    );
  }
}
