part of 'shop_booking_page.dart';

extension _ShopBookingPageWorkspace on _ShopBookingPageState {
  Widget _buildWithReadiness(BuildContext context, bool stayReady) {
    return PopScope(
      canPop: _currentStep <= 1,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop || _currentStep <= 1) {
          return;
        }
        _goToStep(_currentStep - 1);
      },
      child: Scaffold(
        backgroundColor: widget.theme.backgroundColor,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: StreamBuilder<Map<String, dynamic>?>(
            stream: _shopStream,
            builder: (context, headerSnapshot) {
              final appearance = BookingPageAppearance.fromShop(
                headerSnapshot.data ?? _currentShopData ?? {},
              );
              final editorialHeader =
                  (_currentStep == 1 &&
                      const [
                        'editorial',
                        'cream',
                      ].contains(appearance.style)) ||
                  (_currentStep >= 2 &&
                      const ['editorial', 'cream'].contains(appearance.style));
              return AppBar(
                backgroundColor: editorialHeader
                    ? appearance
                          .applyLook(
                            _suiteTheme(
                              headerSnapshot.data ?? _currentShopData,
                            ),
                            frontendTheme:
                                BookingPageAppearance.frontendThemeFromShop(
                                  headerSnapshot.data,
                                ),
                          )
                          .backgroundColor
                    : widget.theme.cardColor,
                foregroundColor: editorialHeader
                    ? appearance
                          .applyLook(
                            _suiteTheme(
                              headerSnapshot.data ?? _currentShopData,
                            ),
                            frontendTheme:
                                BookingPageAppearance.frontendThemeFromShop(
                                  headerSnapshot.data,
                                ),
                          )
                          .textColor
                    : widget.theme.textColor,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                automaticallyImplyLeading: _currentStep <= 1,
                leading: _currentStep > 1
                    ? IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => _goToStep(_currentStep - 1),
                      )
                    : null,
                title: editorialHeader
                    ? BookingAppearanceScope(
                        appearance: appearance,
                        frontendTheme:
                            BookingPageAppearance.frontendThemeFromShop(
                              headerSnapshot.data,
                            ),
                        child: BookingEditorial.brand(
                          shopName:
                              (headerSnapshot.data?['name'] ??
                                      _currentShopData?['name'] ??
                                      '貓咪旅館')
                                  .toString(),
                        ),
                      )
                    : Text(
                        '我要預約',
                        style: TextStyle(
                          color: widget.theme.textColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              );
            },
          ),
        ),
        drawer: widget.useModernDrawer
            ? StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('shops')
                    .doc(widget.shopId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Drawer(
                      child: Center(
                        child: Text(
                          '選單載入失敗',
                          style: TextStyle(color: widget.theme.textColor),
                        ),
                      ),
                    );
                  }

                  final shop = snapshot.data?.data();

                  if (shop == null) {
                    return Drawer(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: widget.theme.primaryColor,
                        ),
                      ),
                    );
                  }

                  return ModernAppDrawer(
                    shopId: widget.shopId,
                    shop: shop,
                    theme: widget.theme,
                  );
                },
              )
            : AppDrawer(
                shopId: widget.shopId,
                shopName: (_currentShopData?['name'] ?? '').toString(),
                theme: widget.theme,
              ),

        body: StreamBuilder<Map<String, dynamic>?>(
          stream: _shopStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('讀取店家資料失敗：${snapshot.error}'));
            }

            final shop = snapshot.data;
            if (shop == null) {
              return const Center(child: Text('找不到店家資料'));
            }

            _currentShopData = shop;

            final List<dynamic> rawServiceTypes = shop['serviceTypes'] ?? [];
            final List<String> serviceTypes = rawServiceTypes
                .map((e) => e.toString())
                .toList();

            if (_selectedServiceType == null && serviceTypes.isNotEmpty) {
              _selectedServiceType = serviceTypes.first;
            }

            final bool bookingEnabled =
                stayReady && StayBookingReadiness.requested(shop);

            if (_isBlacklisted) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Card(
                      color: ShopFrontendTheme.errorSoft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.block,
                              size: 48,
                              color: ShopFrontendTheme.errorColor,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '目前無法使用預約功能',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: ShopFrontendTheme.errorColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '目前無法使用線上預約服務。\n如需協助，請聯繫店家確認。',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: ShopFrontendTheme.errorColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            final appearance = BookingPageAppearance.fromShop(shop);
            final activeTheme = BookingArrivalLayout.themeFor(
              appearance.style,
              appearance: appearance,
              originalTheme: BookingPageAppearance.frontendThemeFromShop(
                shop,
                fallback: widget.theme,
              ),
            );
            return Theme(
              data: ShopFrontendTheme.fromHome(
                activeTheme,
              ).toMaterialTheme(Theme.of(context)),
              child: BookingAppearanceScope(
                appearance: appearance,
                frontendTheme: BookingPageAppearance.frontendThemeFromShop(
                  shop,
                  fallback: widget.theme,
                ),
                child: BookingBackgroundSurface(
                  theme: activeTheme,
                  child: Column(
                    children: <Widget>[
                      BookingStepIndicator(
                        currentStep: _currentStep,
                        theme: activeTheme,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          key: PageStorageKey<String>(
                            'shop_booking_scroll_$_currentStep',
                          ),
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            BookingPageAppearance.fromShop(shop).compact
                                ? 8
                                : 16,
                            8,
                            BookingPageAppearance.fromShop(shop).compact
                                ? 8
                                : 16,
                            16,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    BookingPageAppearance.fromShop(shop).narrow
                                    ? 600
                                    : 760,
                              ),
                              child: _buildStepContent(
                                shop: shop,
                                bookingEnabled: bookingEnabled,
                              ),
                            ),
                          ),
                        ),
                      ),
                      BookingStickyBar(
                        theme: activeTheme,
                        child: _buildStepBottomBar(
                          shop: shop,
                          serviceTypes: serviceTypes,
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
  }

  HomeThemeModel _suiteTheme(Map<String, dynamic>? shop) =>
      BookingArrivalLayout.themeFor(
        BookingPageAppearance.fromShop(shop).style,
        appearance: BookingPageAppearance.fromShop(shop),
        originalTheme: BookingPageAppearance.frontendThemeFromShop(
          shop,
          fallback: widget.theme,
        ),
      );

  bool get _editorialActive {
    final a = BookingPageAppearance.fromShop(_currentShopData ?? {});
    return (_currentStep == 1 &&
            const ['editorial', 'cream'].contains(a.style)) ||
        (_currentStep == 2 &&
            const ['editorial', 'cream'].contains(a.serviceStyle));
  }
}
