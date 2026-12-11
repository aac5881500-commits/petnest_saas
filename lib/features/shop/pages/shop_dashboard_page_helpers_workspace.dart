part of 'shop_dashboard_page.dart';

extension _ShopDashboardPageWorkspace on _ShopDashboardPageState {
  Widget _buildSplitContent(BuildContext context) {
    if (!_roleLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_currentUserRole == null) {
      return const Scaffold(body: Center(child: Text('查無店家權限')));
    }

    if (!_hasAnyDashboardPermission && _currentUserRole != ShopRoles.staff) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 1,
          title: const Text('權限限制'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/home');
              }
            },
          ),
        ),
        body: const Center(child: Text('你沒有任何後台功能權限')),
      );
    }
    return StreamBuilder<Map<String, dynamic>?>(
      key: ValueKey(widget.shopId),
      stream: _shopStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('店家後台')),
            body: Center(child: Text('讀取失敗：${snapshot.error}')),
          );
        }

        final shop = snapshot.data;
        if (shop == null) {
          return const Scaffold(body: Center(child: Text('找不到店家資料')));
        }

        final accountStatus = (shop['accountStatus'] ?? 'normal').toString();
        final shopStatus = (shop['status'] ?? 'active').toString();

        if (!InspectionOwnerContext.active &&
            (accountStatus == 'suspended' || shopStatus == 'suspended')) {
          return Scaffold(
            appBar: AppBar(title: const Text('帳號停權')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.block, size: 72, color: Colors.red),

                    const SizedBox(height: 20),

                    const Text(
                      '此店家帳號目前已停權',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text('如有疑問請聯絡平台處理', textAlign: TextAlign.center),
                    if (shop['ownerUid'] ==
                        FirebaseAuth.instance.currentUser?.uid)
                      TextButton.icon(
                        icon: const Icon(Icons.credit_card_off_outlined),
                        label: const Text('查看平台收費／停止自動續訂'),
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PlatformBillingPage(shopId: widget.shopId),
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: 180,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.support_agent),
                        label: const Text('聯絡平台'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ShopContactPlatformPage(
                                shopId: widget.shopId,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          );
        }

        final isComplete =
            InspectionOwnerContext.active || _isProfileComplete(shop);
        final remindSetup = ShopAdminWelcome.shouldRemind(
          shop: shop,
          profileComplete: isComplete,
        );
        _scheduleAdminWelcome(shop);
        final bool canUsePublicPage = ShopPlanService.canUsePublicPage(shop);
        final bool canOpenFrontend = isComplete && canUsePublicPage;
        final String shopCode = (shop['shopCode'] ?? '').toString().trim();
        final enabledModules = ShopService.instance.normalizeEnabledModules(
          shop['enabledModules'],
        );
        final visibleModules = _buildVisibleModules(
          enabledModules: enabledModules,
        );
        final ColorScheme colors = Theme.of(context).colorScheme;
        final double pageWidth = MediaQuery.sizeOf(context).width;
        final _DashboardMetrics metrics = _DashboardLayout.metrics(pageWidth);
        return StreamBuilder<DaycareSettingsModel>(
          key: ValueKey(widget.shopId),
          stream: visibleModules.contains(ShopModules.catHotel)
              ? _daycareStream
              : null,
          builder: (context, daycareSnapshot) {
            final daycareOn = DaycareSettingsService.instance.isEnabledForShop(
              shop: shop,
              settings: daycareSnapshot.data,
            );
            return ShopAdminWorkspaceScope(
              controller: _workspace,
              child: _DashboardModuleHost(
                modules: visibleModules,
                builder: (context, tabController) => LayoutBuilder(
                  builder: (context, outerConstraints) {
                    final sideNavigation = outerConstraints.maxWidth >= 1200;
                    final workspaceWidth =
                        outerConstraints.maxWidth - (sideNavigation ? 240 : 0);
                    final frontendAvailableWidth = _frontendAvailableWidth(
                      workspaceWidth,
                      viewportWidth: pageWidth,
                    );
                    final basicTab = _BasicInfoTab(
                      shopId: widget.shopId,
                      shop: shop,
                      currentUserRole: _currentUserRole,
                      memberData: _currentMemberData,
                      isProfileComplete: isComplete,
                      showSetupReminder: remindSetup,
                      onPreviewFrontend: () => _handleFrontendPreview(
                        shopCode: shopCode,
                        pageWidth: frontendAvailableWidth,
                        forceOpen: true,
                      ),
                    );
                    final sections = basicTab
                        .menuChildren(context)
                        .whereType<_DashboardSection>()
                        .toList();
                    final catTab = _CatHotelTab(
                      shopId: widget.shopId,
                      shop: shop,
                      isProfileComplete: isComplete,
                      memberData: _currentMemberData,
                      daycareOn: daycareOn,
                    );
                    final catSections = catTab.menuChildren(context);
                    final activeModule = visibleModules.isEmpty
                        ? null
                        : visibleModules[tabController.index];
                    final navigation = activeModule == ShopModules.catHotel
                        ? _catNavigation
                        : _basicNavigation;
                    final activeSections = activeModule == ShopModules.catHotel
                        ? catSections
                        : sections;
                    Future<void> openEntry(
                      String id, {
                      bool Function()? stillCurrent,
                    }) async {
                      final basicEntry = sections
                          .expand((section) => section.children)
                          .whereType<_MenuTile>()
                          .any((entry) => entry.destinationId == id);
                      final module = basicEntry
                          ? ShopModules.basicInfo
                          : ShopModules.catHotel;
                      final targetNavigation = basicEntry
                          ? _basicNavigation
                          : _catNavigation;
                      if (!visibleModules.contains(module)) return;
                      final entries = (basicEntry ? sections : catSections)
                          .expand((section) => section.children)
                          .whereType<_MenuTile>();
                      final matching = entries.where(
                        (entry) => entry.destinationId == id,
                      );
                      if (matching.isEmpty || !matching.first.enabled) return;
                      final entry = matching.first;
                      if (entry.pageBuilder == null) {
                        entry.onTap?.call();
                        return;
                      }
                      final actualNavigation =
                          visibleModules[tabController.index] ==
                              ShopModules.catHotel
                          ? _catNavigation
                          : _basicNavigation;
                      if (visibleModules[tabController.index] != module) {
                        await actualNavigation.switchTo(
                          stillCurrent: stillCurrent,
                          afterLeave: () => tabController.index = visibleModules
                              .indexOf(module),
                        );
                        if (tabController.index !=
                            visibleModules.indexOf(module)) {
                          return;
                        }
                      }
                      await targetNavigation.switchTo(
                        stillCurrent: stillCurrent,
                        id: id,
                        page: entry.pageBuilder,
                        afterLeave: () => tabController.index = visibleModules
                            .indexOf(module),
                      );
                    }

                    Future<void> selectModule(int index) => navigation.switchTo(
                      afterLeave: () => tabController.animateTo(index),
                    );
                    final featureTour = _featureTour;
                    featureTour.configure({
                      for (final entry
                          in catSections
                              .expand((s) => s.children)
                              .whereType<_MenuTile>())
                        if (entry.destinationId != null)
                          entry.destinationId!:
                              entry.enabled &&
                              (entry.destinationId != 'ShopPolicyPage' ||
                                  (_can(ShopPermissionKeys.managePolicy) &&
                                      ShopPlanService.canUsePolicySettings(
                                        shop,
                                      ))),
                    });
                    featureTour.selectCat = () async {
                      final session = featureTour.session;
                      bool current() =>
                          mounted &&
                          identical(featureTour, _featureTour) &&
                          session == featureTour.session &&
                          FirebaseAuth.instance.currentUser?.uid ==
                              featureTour.uid;
                      if (FirebaseAuth.instance.currentUser?.uid !=
                          featureTour.uid) {
                        return false;
                      }
                      final index = visibleModules.indexOf(
                        ShopModules.catHotel,
                      );
                      if (index < 0) return false;
                      final actualNavigation =
                          visibleModules[tabController.index] ==
                              ShopModules.catHotel
                          ? _catNavigation
                          : _basicNavigation;
                      await actualNavigation.switchTo(
                        stillCurrent: current,
                        afterLeave: () => tabController.index = index,
                      );
                      if (!current() || tabController.index != index) {
                        return false;
                      }
                      if (actualNavigation != _catNavigation) {
                        await _catNavigation.switchTo(stillCurrent: current);
                      } else if (_catNavigation.hasDetail) {
                        // The first leave check was cancelled or is still busy.
                        // Do not immediately ask the same guard a second time.
                        return false;
                      }
                      await WidgetsBinding.instance.endOfFrame;
                      return current() &&
                          tabController.index == index &&
                          !_catNavigation.hasDetail;
                    };
                    featureTour.returnToMenu = () async {
                      // The inner menu alone does not prove the visible module.
                      return await featureTour.selectCat?.call() == true &&
                          mounted &&
                          visibleModules[tabController.index] ==
                              ShopModules.catHotel &&
                          !_catNavigation.hasDetail;
                    };
                    featureTour.isPageVisible = (id) =>
                        mounted &&
                        identical(featureTour, _featureTour) &&
                        FirebaseAuth.instance.currentUser?.uid ==
                            featureTour.uid &&
                        visibleModules[tabController.index] ==
                            ShopModules.catHotel &&
                        (_catNavigation.selected == id ||
                            (!featureTour.inPage && !_catNavigation.hasDetail));
                    featureTour.recoverPage = (id) async {
                      if (!featureTour.inPage) {
                        return await featureTour.returnToMenu?.call() == true;
                      }
                      if (featureTour.isPageVisible?.call(id) == true &&
                          !featureTour.hasTargetError) {
                        return true;
                      }
                      final session = featureTour.session;
                      bool current() =>
                          mounted &&
                          identical(featureTour, _featureTour) &&
                          featureTour.active &&
                          featureTour.session == session &&
                          featureTour.current == id;
                      if (featureTour.hasTargetError) {
                        await _catNavigation.switchTo(stillCurrent: current);
                        if (!current() || _catNavigation.hasDetail) {
                          return false;
                        }
                      }
                      await openEntry(id, stillCurrent: current);
                      return mounted &&
                          visibleModules[tabController.index] ==
                              ShopModules.catHotel &&
                          _catNavigation.selected == id;
                    };
                    _consumeFeatureTour();
                    return ShopDashboardNavigationScope(
                      key: _navigationScopeKey,
                      navigation: navigation,
                      desktop: sideNavigation,
                      openEntry: openEntry,
                      child: ShopFeatureTourHost(
                        controller: _featureTour,
                        child: Scaffold(
                          backgroundColor: _DashboardLayout.pageBg,
                          appBar: AppBar(
                            automaticallyImplyLeading: false,
                            leading: sideNavigation
                                ? null
                                : ShopPlatformHomeButton(
                                    compact: true,
                                    onPressed: _returnToPlatformHome,
                                  ),
                            backgroundColor: Colors.white,
                            foregroundColor: _DashboardLayout.ink,
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            title: Text(
                              shop['name'] ?? '店家後台',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: metrics.appBarTitleSize,
                                fontWeight: FontWeight.w700,
                                color: _DashboardLayout.ink,
                              ),
                            ),
                            actions: <Widget>[
                              ListenableBuilder(
                                listenable: _workspace.chat,
                                builder: (context, _) {
                                  final currentFrontendWidth =
                                      _frontendAvailableWidth(
                                        workspaceWidth,
                                        viewportWidth: pageWidth,
                                      );
                                  return _buildFrontendAppBarButton(
                                    canUse: canOpenFrontend,
                                    isProfileComplete: isComplete,
                                    canUsePublicPage: canUsePublicPage,
                                    panelOpen:
                                        _frontendOpenPref &&
                                        !_editorHasLivePreview &&
                                        canOpenFrontend &&
                                        ShopFrontendPreviewFrame.canShowInlinePreview(
                                          currentFrontendWidth,
                                        ),
                                    showLabel:
                                        pageWidth >=
                                        _DashboardLayout.phoneBreakpoint,
                                    shopCode: shopCode,
                                    pageWidth: currentFrontendWidth,
                                  );
                                },
                              ),
                              ShopTaskCenterButton(shopId: widget.shopId),
                            ],
                            bottom: sideNavigation
                                ? null
                                : TabBar(
                                    controller: tabController,
                                    onTap: (index) {
                                      if (navigation.hasDetail) {
                                        tabController.index =
                                            tabController.previousIndex;
                                        selectModule(index);
                                      }
                                    },
                                    isScrollable: true,
                                    tabAlignment: TabAlignment.start,
                                    labelColor: colors.primary,
                                    unselectedLabelColor: const Color(
                                      0xFF4B5563,
                                    ),
                                    labelStyle: TextStyle(
                                      fontSize: metrics.tabLabelSelected,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    unselectedLabelStyle: TextStyle(
                                      fontSize: metrics.tabLabelUnselected,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    labelPadding: EdgeInsets.symmetric(
                                      horizontal: metrics.tabLabelPadH,
                                    ),
                                    indicatorSize: TabBarIndicatorSize.label,
                                    indicator: UnderlineTabIndicator(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide: BorderSide(
                                        width: metrics.tabIndicatorHeight,
                                        color: colors.primary,
                                      ),
                                    ),
                                    dividerColor: _DashboardLayout.cardBorder,
                                    tabs: visibleModules
                                        .map(
                                          (module) => Tab(
                                            height: metrics.tabHeight,
                                            text: _moduleLabel(module),
                                            icon: Icon(
                                              _moduleIcon(module),
                                              size: metrics.tabIconSize,
                                            ),
                                            iconMargin: EdgeInsets.only(
                                              bottom: metrics.tabIconGap,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                          ),
                          body: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (sideNavigation)
                                _DashboardSideNavigation(
                                  onPlatformHome: _returnToPlatformHome,
                                  modules: visibleModules,
                                  controller: tabController,
                                  labelFor: _moduleLabel,
                                  iconFor: _moduleIcon,
                                  sections: activeSections,
                                  navigation: navigation,
                                  detailModule: navigation.moduleId,
                                  onModuleSelected: selectModule,
                                  onOpen: openEntry,
                                ),
                              Expanded(
                                child: Column(
                                  children: [
                                    if (!isComplete && !remindSetup)
                                      Align(
                                        alignment: Alignment.topCenter,
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth:
                                                _DashboardLayout.maxContentWidth(
                                                  pageWidth,
                                                ),
                                          ),
                                          child: Container(
                                            width: double.infinity,
                                            margin: EdgeInsets.fromLTRB(
                                              metrics.pagePadH,
                                              metrics.pagePadV,
                                              metrics.pagePadH,
                                              0,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFF4E8),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(0xFFFFD8A8),
                                              ),
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Icon(
                                                  Icons.warning_amber_rounded,
                                                  color: Colors.orange.shade700,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 8),
                                                const Expanded(
                                                  child: Text(
                                                    '⚠️ 請先完成店家基本資料，才能使用完整功能',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          _DashboardLayout.ink,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    Expanded(
                                      child: LayoutBuilder(
                                        builder:
                                            (
                                              BuildContext context,
                                              BoxConstraints constraints,
                                            ) {
                                              final Widget
                                              tabViews = TabBarView(
                                                controller: tabController,
                                                physics:
                                                    sideNavigation ||
                                                        navigation.hasDetail
                                                    ? const NeverScrollableScrollPhysics()
                                                    : null,
                                                key: _frontendTabBarViewKey,
                                                children: visibleModules
                                                    .map(
                                                      (module) => KeyedSubtree(
                                                        key: ValueKey(module),
                                                        child: () {
                                                          switch (module) {
                                                            case ShopModules
                                                                .basicInfo:
                                                              return ShopDashboardContentNavigator(
                                                                navigation:
                                                                    _basicNavigation,
                                                                child: _BasicInfoTab(
                                                                  shopId: widget
                                                                      .shopId,
                                                                  shop: shop,
                                                                  currentUserRole:
                                                                      _currentUserRole,
                                                                  memberData:
                                                                      _currentMemberData,
                                                                  isProfileComplete:
                                                                      isComplete,
                                                                  showSetupReminder:
                                                                      remindSetup,
                                                                  onPreviewFrontend: () => _handleFrontendPreview(
                                                                    shopCode:
                                                                        shopCode,
                                                                    pageWidth: _frontendAvailableWidth(
                                                                      constraints
                                                                          .maxWidth,
                                                                      viewportWidth:
                                                                          pageWidth,
                                                                    ),
                                                                    forceOpen:
                                                                        true,
                                                                  ),
                                                                ),
                                                              );
                                                            case ShopModules
                                                                .catHotel:
                                                              return ShopDashboardContentNavigator(
                                                                navigation:
                                                                    _catNavigation,
                                                                child: catTab,
                                                              );
                                                            case ShopModules
                                                                .dogHotel:
                                                              return ShopServiceModuleHub(
                                                                key: ValueKey(
                                                                  '${widget.shopId}-dog_hotel',
                                                                ),
                                                                shopId: widget
                                                                    .shopId,
                                                                module:
                                                                    PetServiceModule.byId(
                                                                      'dog_hotel',
                                                                    ),
                                                                canConfigure:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookingSettings,
                                                                    ),
                                                                canManage:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookings,
                                                                    ),
                                                              );
                                                            case ShopModules
                                                                .grooming:
                                                              return ShopServiceModuleHub(
                                                                key: ValueKey(
                                                                  '${widget.shopId}-grooming',
                                                                ),
                                                                shopId: widget
                                                                    .shopId,
                                                                module:
                                                                    PetServiceModule.byId(
                                                                      'grooming',
                                                                    ),
                                                                canConfigure:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookingSettings,
                                                                    ),
                                                                canManage:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookings,
                                                                    ),
                                                              );
                                                            case ShopModules
                                                                .hospital:
                                                              return ShopServiceModuleHub(
                                                                key: ValueKey(
                                                                  '${widget.shopId}-hospital',
                                                                ),
                                                                shopId: widget
                                                                    .shopId,
                                                                module:
                                                                    PetServiceModule.byId(
                                                                      'hospital',
                                                                    ),
                                                                canConfigure:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookingSettings,
                                                                    ),
                                                                canManage:
                                                                    _currentUserRole ==
                                                                        ShopRoles
                                                                            .owner ||
                                                                    _can(
                                                                      ShopPermissionKeys
                                                                          .manageBookings,
                                                                    ),
                                                              );
                                                            case ShopModules
                                                                .store:
                                                              return ShopStoreHubPage(
                                                                shopId: widget
                                                                    .shopId,
                                                                memberData:
                                                                    _currentMemberData,
                                                              );
                                                            case ShopModules
                                                                .reports:
                                                              return _ReportsTab(
                                                                shopId: widget
                                                                    .shopId,
                                                                currentUserRole:
                                                                    _currentUserRole,
                                                              );
                                                            case ShopModules
                                                                .inventory:
                                                              return _InventoryTab(
                                                                shopId: widget
                                                                    .shopId,
                                                                isProfileComplete:
                                                                    isComplete,
                                                                memberData:
                                                                    _currentMemberData,
                                                              );
                                                            default:
                                                              return const Center(
                                                                child: Text(
                                                                  '模組尚未定義',
                                                                ),
                                                              );
                                                          }
                                                        }(),
                                                      ),
                                                    )
                                                    .toList(),
                                              );

                                              final Widget liveFrontend =
                                                  ShopFrontendPreviewFrame(
                                                    key: _frontendPreviewKey,
                                                    shopId: widget.shopId,
                                                    shopCode: shopCode,
                                                    showExpand: true,
                                                    expanded: _frontendExpanded,
                                                    scaleToFit:
                                                        !_frontendExpanded,
                                                    onToggleExpand:
                                                        _toggleFrontendExpand,
                                                    onClose:
                                                        _closeFrontendPanel,
                                                  );

                                              return ListenableBuilder(
                                                listenable: Listenable.merge(
                                                  <Listenable>[
                                                    _workspace,
                                                    _workspace.chat,
                                                  ],
                                                ),
                                                builder:
                                                    (
                                                      BuildContext context,
                                                      Widget? child,
                                                    ) {
                                                      final layoutMain =
                                                          constraints.maxWidth;
                                                      final frontendWanted =
                                                          _frontendPrefsLoaded &&
                                                          !_editorHasLivePreview &&
                                                          _frontendOpenPref &&
                                                          canOpenFrontend &&
                                                          ShopFrontendPreviewFrame.canShowInlinePreview(
                                                            layoutMain,
                                                          );
                                                      final showInline =
                                                          frontendWanted &&
                                                          !_frontendExpanded;
                                                      final showExpanded =
                                                          frontendWanted &&
                                                          _frontendExpanded;
                                                      final frontendWidth =
                                                          ShopFrontendPreviewFrame.inlineWidthFor(
                                                            layoutMain,
                                                          );
                                                      final management = SizedBox.expand(
                                                        child: Stack(
                                                          children: [
                                                            Row(
                                                              key: const Key(
                                                                'shop-dashboard-frontend-inline-split',
                                                              ),
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .stretch,
                                                              children: [
                                                                if (showInline) ...[
                                                                  SizedBox(
                                                                    key: ShopDashboardLiveFrontendOverlay
                                                                        .overlayKey,
                                                                    width:
                                                                        frontendWidth,
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(
                                                                        vertical:
                                                                            12,
                                                                      ),
                                                                      child:
                                                                          liveFrontend,
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width: ShopFrontendPreviewFrame
                                                                        .inlineColumnGap,
                                                                  ),
                                                                ],
                                                                Expanded(
                                                                  child: _DashboardWorkspaceScope(
                                                                    enabled:
                                                                        !showInline &&
                                                                        !showExpanded,
                                                                    child:
                                                                        tabViews,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            if (showExpanded)
                                                              Positioned.fill(
                                                                key: ShopDashboardLiveFrontendOverlay
                                                                    .overlayKey,
                                                                child: ColoredBox(
                                                                  color: const Color(
                                                                    0x99000000,
                                                                  ),
                                                                  child: Center(
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(
                                                                        vertical:
                                                                            12,
                                                                        horizontal:
                                                                            24,
                                                                      ),
                                                                      child: ConstrainedBox(
                                                                        constraints: BoxConstraints(
                                                                          maxWidth:
                                                                              ShopFrontendPhoneFrame.liveLogicalWidth +
                                                                              ShopFrontendPreviewFrame.inlineCanvasInset,
                                                                          maxHeight:
                                                                              constraints.maxHeight,
                                                                        ),
                                                                        child:
                                                                            liveFrontend,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      );
                                                      return management;
                                                    },
                                              );
                                            },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}
