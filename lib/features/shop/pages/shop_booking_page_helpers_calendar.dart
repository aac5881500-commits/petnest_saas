part of 'shop_booking_page.dart';

extension _ShopBookingPageCalendar on _ShopBookingPageState {
  Future<FrontCalendarPayload> _buildFrontCalendarPayload({
    required Map<String, dynamic> shop,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    final List<String> dates = <String>[];
    DateTime cursor = _dateOnly(firstDate);
    final DateTime last = _dateOnly(lastDate);
    while (!cursor.isAfter(last)) {
      dates.add(_formatDate(cursor));
      cursor = cursor.add(const Duration(days: 1));
    }
    final Map<String, dynamic> availability = await StayBookingFunctionService
        .instance
        .getAvailability(shopId: widget.shopId, dates: dates);
    final Object? rawDays = availability['dates'];
    if (rawDays is! List) {
      throw const StayBookingFunctionException(
        StayBookingFunctionService.availabilityUnavailable,
      );
    }
    final Map<String, int> remainingRoomsMap = <String, int>{};
    final Set<String> fullDateKeys = <String>{};
    for (final Object? row in rawDays) {
      if (row is! Map) {
        throw const StayBookingFunctionException(
          StayBookingFunctionService.availabilityUnavailable,
        );
      }
      final String key = (row['date'] ?? '').toString();
      final Object? rawRemaining = row['remaining'];
      if (key.isEmpty || rawRemaining is! num) {
        throw const StayBookingFunctionException(
          StayBookingFunctionService.availabilityUnavailable,
        );
      }
      final int remaining = rawRemaining.toInt();
      if (remaining < 0) {
        throw const StayBookingFunctionException(
          StayBookingFunctionService.availabilityUnavailable,
        );
      }
      remainingRoomsMap[key] = remaining;
      if (remaining <= 0 || row['available'] == false) {
        fullDateKeys.add(key);
      }
    }
    if (remainingRoomsMap.length != dates.length) {
      throw const StayBookingFunctionException(
        StayBookingFunctionService.availabilityUnavailable,
      );
    }
    return FrontCalendarHelper.buildPayload(
      shopId: widget.shopId,
      shop: shop,
      firstDate: firstDate,
      lastDate: lastDate,
      skipRoomInventory: true,
      remainingPetsMap: remainingRoomsMap,
      extraFullDateKeys: fullDateKeys,
      markFullRoomsUnbookable: false,
    );
  }

  Future<void> _handleCalendarTap({
    required Map<String, dynamic> shop,
    required DateTime date,
  }) async {
    final tapped = _dateOnly(date);

    if (_checkingRange || _submitting) return;

    /// 第一次點 or 重選
    if (_tempStartDate == null ||
        (_tempStartDate != null && _tempEndDate != null)) {
      _updateSplitState(() {
        _tempStartDate = tapped;
        _tempEndDate = null;
      });

      return;
    }

    /// 第二次點
    if (_tempEndDate == null) {
      /// 點到比開始早 → 重設開始
      if (!tapped.isAfter(_tempStartDate!)) {
        /// 🔥 同一天 → 自動+1天（安全寫法）
        final sameDay =
            tapped.year == _tempStartDate!.year &&
            tapped.month == _tempStartDate!.month &&
            tapped.day == _tempStartDate!.day;

        if (sameDay) {
          final nextDay = _tempStartDate!.add(const Duration(days: 1));
          final payload = await _calendarFuture;

          if (payload != null) {
            final key = ShopService.instance.formatDateKey(nextDay);

            /// ❌ 隔天是關閉日
            if (payload.blockedDateKeys.contains(key)) {
              _showSnackBar('隔天為休息日，請重新選擇');

              _updateSplitState(() {
                _tempStartDate = null;
                _tempEndDate = null;
              });

              return;
            }

            /// ❌ 隔天滿房
            if (payload.unbookableDateKeys.contains(key)) {
              _showSnackBar('隔天已滿房，請重新選擇');

              _updateSplitState(() {
                _tempStartDate = null;
                _tempEndDate = null;
              });

              return;
            }
          }

          /// ✅ 正常才走這裡
          _updateSplitState(() {
            _tempEndDate = nextDay;
            _rangeMessage = ''; // 🔥 清掉錯誤訊息
          });

          return;
        }

        /// 🔥 比開始早 → 重選開始
        _updateSplitState(() {
          _tempStartDate = tapped;
          _tempEndDate = null;
          _rangeMessage = ''; // 🔥 清掉
        });

        return;
      }

      /// 🔥 檢查區間內是否有不可預約
      final payload = await _calendarFuture;

      if (payload != null) {
        DateTime temp = _tempStartDate!;

        while (!temp.isAfter(tapped.subtract(const Duration(days: 1)))) {
          final key = ShopService.instance.formatDateKey(temp);

          /// ❌ 有關閉日
          if (payload.blockedDateKeys.contains(key)) {
            _showSnackBar('區間包含關閉日期');
            return;
          }

          /// ❌ 房滿
          if (payload.unbookableDateKeys.contains(key)) {
            _showSnackBar('區間包含已滿日期');
            return;
          }

          temp = temp.add(const Duration(days: 1));
        }
      }

      /// 正常設定結束
      _updateSplitState(() {
        _tempEndDate = tapped;
        _rangeMessage = ''; // 🔥 清掉
      });

      return;
    }
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _openCalendarDialog(Map<String, dynamic> shop) async {
    final today = _dateOnly(DateTime.now());
    final maxDays = _toInt(shop['maxAdvanceBookingDays'], fallback: 30);

    _tempStartDate = _startDate;
    _tempEndDate = _endDate;

    // 🔥 當前月份範圍
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final lastDay = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0);

    // 🔥 只抓一次
    _calendarFuture = _buildFrontCalendarPayload(
      shop: shop,
      firstDate: firstDay,
      lastDate: lastDay,
    );

    final appearance = BookingPageAppearance.fromShop(shop);
    showBookingCalendarSurface(
      context: context,
      presentation: appearance.calendarPresentation,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setInnerState) {
            return FutureBuilder<FrontCalendarPayload>(
              future: _calendarFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      StayBookingFunctionService.availabilityUnavailable,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: Text('沒有資料'));
                }

                final payload = snapshot.data!;

                final calendarTheme = BookingArrivalLayout.themeFor(
                  appearance.style,
                  appearance: appearance,
                  originalTheme: widget.theme,
                );
                return BookingCalendarDialog(
                  backgroundColor:
                      appearance.calendarBackgroundFor(calendarTheme) == null
                      ? null
                      : Color(appearance.calendarBackgroundFor(calendarTheme)!),
                  visualStyle: appearance.calendarStyle,
                  presentation: appearance.calendarPresentation,
                  density: appearance.calendarDensity,
                  accentColor:
                      appearance.calendarAccentFor(calendarTheme) == null
                      ? null
                      : Color(appearance.calendarAccentFor(calendarTheme)!),
                  payload: payload,
                  calendarMonth: _calendarMonth,
                  today: today,
                  maxDays: maxDays,
                  tempStartDate: _tempStartDate,
                  tempEndDate: _tempEndDate,
                  rangeMessage: _rangeMessage,

                  onMonthChanged: (newMonth) {
                    if (!mounted) return;

                    final firstDay = DateTime(newMonth.year, newMonth.month, 1);

                    final lastDay = DateTime(
                      newMonth.year,
                      newMonth.month + 1,
                      0,
                    );

                    setInnerState(() {
                      _calendarMonth = newMonth;

                      _calendarFuture = _buildFrontCalendarPayload(
                        shop: shop,
                        firstDate: firstDay,
                        lastDate: lastDay,
                      );
                    });
                  },

                  onDayTap: (date) async {
                    await _handleCalendarTap(shop: shop, date: date);

                    if (!mounted) return;

                    setInnerState(() {});
                  },

                  onCancel: () {
                    Navigator.pop(context);
                  },

                  onConfirm: () async {
                    _updateSplitState(() {
                      _resetMedicationIfDatesChanged(
                        _tempStartDate,
                        _tempEndDate,
                      );
                      _startDate = _tempStartDate;
                      _endDate = _tempEndDate;
                      _selectedDailyCareAddonId = null;

                      _rangeChecked = true;
                      _rangeBookable = true;
                      _rangeMessage = '';
                    });

                    if (!mounted) return;
                    Navigator.pop(context);
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
