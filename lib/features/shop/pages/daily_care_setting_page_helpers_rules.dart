part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageRules on _DailyCareSettingPageState {
  Widget _modeSelector({
    required String value,
    required ValueChanged<String> onChanged,
    required bool daycare,
    required bool allowByOffer,
  }) {
    final List<_ReportModeOption> options = <_ReportModeOption>[
      const _ReportModeOption(
        value: DailyCareReportMode.includedFixed,
        title: '固定提供',
        subtitle: '所有訂單提供相同場次數量與名稱',
      ),
      if (allowByOffer)
        _ReportModeOption(
          value: DailyCareReportMode.includedByOffer,
          title: '依房型提供',
          subtitle: daycare
              ? '依安親房型設定場次，購買時即確定，不等分房。'
              : '各房型只設定回報幾場與各場名稱，購買房型時即確定。',
        ),
      const _ReportModeOption(
        value: DailyCareReportMode.paidAddon,
        title: '付費加購',
        subtitle: '店家不免費提供；顧客購買後才享有回報及可附照片的服務。',
      ),
    ];
    final String selectorValue =
        options.any((_ReportModeOption option) => option.value == value)
        ? value
        : '';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth >= 440;
        if (!compact) {
          return RadioGroup<String>(
            groupValue: selectorValue,
            onChanged: (String? next) {
              if (next != null) {
                onChanged(next);
              }
            },
            child: Column(
              children: <Widget>[
                for (final _ReportModeOption option in options)
                  RadioListTile<String>(
                    value: option.value,
                    title: Text(option.title),
                    subtitle: Text(option.subtitle),
                  ),
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int index = 0; index < options.length; index++) ...<Widget>[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: _ReportModeCard(
                  option: options[index],
                  selected: selectorValue == options[index].value,
                  onTap: () => onChanged(options[index].value),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStayRuleCard() {
    return _SettingCard(
      title: '住宿回報規則',
      subtitle: _shopDaycareOn
          ? '住宿獨立保存啟用狀態、模式、場次與付費方案。開啟後，入住中的房間才會出現住宿照護紀錄填寫入口。此開關不控制安親。'
          : '住宿獨立保存啟用狀態、模式、場次與付費方案。開啟後，入住中的房間才會出現住宿照護紀錄填寫入口。',
      trailing: _EnableSwitch(
        label: '啟用',
        value: _enabled,
        switchKey: const Key('stay-report-enabled'),
        onChanged: (bool value) {
          _updateSplitState(() {
            _enabled = value;
          });
        },
      ),
      dimmed: !_enabled,
      child: Column(
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '回報日期依住宿晚數計算：入住日包含，退房日不包含。',
              style: TextStyle(height: 1.4),
            ),
          ),
          const SizedBox(height: 8),
          _modeSelector(
            value: _stayReportMode,
            onChanged: (String value) {
              _updateSplitState(() {
                _stayReportMode = value;
              });
            },
            daycare: false,
            allowByOffer: true,
          ),
          if (_stayReportMode == DailyCareReportMode.includedFixed) ...<Widget>[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _sessionCount,
              decoration: const InputDecoration(labelText: '每天回報幾場'),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 1, child: Text('1 場')),
                DropdownMenuItem<int>(value: 2, child: Text('2 場')),
                DropdownMenuItem<int>(value: 3, child: Text('3 場')),
              ],
              onChanged: (int? value) {
                if (value == null) {
                  return;
                }
                _updateSplitState(() {
                  _sessionCount = value;
                  _syncSessionLabelControllers(_sessionCount);
                });
              },
            ),
            ..._sessionNameFields(_sessionCount, _sessionLabelControllers),
          ],
          if (_stayReportMode == DailyCareReportMode.includedByOffer)
            _roomTypeQuotaEditor(),
          if (_stayReportMode == DailyCareReportMode.paidAddon)
            _paidPlanEditor(daycare: false),
        ],
      ),
    );
  }

  List<Widget> _sessionNameFields(
    int count,
    List<TextEditingController> controllers,
  ) {
    final int safeCount = count < 0
        ? 0
        : (count > controllers.length ? controllers.length : count);
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = 8;
            const double minFieldWidth = 160;
            final bool sideBySide =
                safeCount > 1 &&
                constraints.maxWidth >=
                    safeCount * minFieldWidth + (safeCount - 1) * gap;
            final List<Widget> fields = List<Widget>.generate(safeCount, (
              int index,
            ) {
              return TextField(
                controller: controllers[index],
                decoration: InputDecoration(labelText: '第 ${index + 1} 場名稱'),
                onChanged: (_) => _updateSplitState(() {}),
              );
            });
            if (!sideBySide) {
              return Column(
                children: <Widget>[
                  for (
                    int index = 0;
                    index < fields.length;
                    index++
                  ) ...<Widget>[
                    if (index > 0) const SizedBox(height: 8),
                    fields[index],
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int index = 0; index < fields.length; index++) ...<Widget>[
                  if (index > 0) const SizedBox(width: gap),
                  Expanded(child: fields[index]),
                ],
              ],
            );
          },
        ),
      ),
    ];
  }

  Widget _paidPlanEditor({required bool daycare}) {
    final DailyCarePaidPlan plan = _clampedPaidPlan(
      daycare ? _daycarePaidPlan : _stayPaidPlan,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: TextEditingController(text: plan.name)
            ..selection = TextSelection.collapsed(offset: plan.name.length),
          decoration: const InputDecoration(labelText: '方案名稱'),
          onChanged: (String value) {
            _updateSplitState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(name: value);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(name: value);
              }
            });
          },
        ),
        TextField(
          controller: TextEditingController(text: plan.description)
            ..selection = TextSelection.collapsed(
              offset: plan.description.length,
            ),
          decoration: const InputDecoration(labelText: '方案說明'),
          maxLines: 2,
          onChanged: (String value) {
            _updateSplitState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(
                  description: value,
                );
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(description: value);
              }
            });
          },
        ),
        if (!daycare)
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: DailyCareReportMode.normalizeChargeUnit(
              plan.chargeUnit,
            ),
            decoration: const InputDecoration(labelText: '收費方式'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: DailyCareReportMode.chargePerServiceDay,
                child: Text('每日計費（依服務日期）'),
              ),
              DropdownMenuItem<String>(
                value: DailyCareReportMode.chargeOncePerStay,
                child: Text('整筆住宿收費一次'),
              ),
            ],
            onChanged: (String? value) {
              if (value == null) {
                return;
              }
              _updateSplitState(() {
                _stayPaidPlan = _stayPaidPlan.copyWith(chargeUnit: value);
              });
            },
          ),
        TextField(
          keyboardType: TextInputType.number,
          controller: TextEditingController(text: '${plan.price}')
            ..selection = TextSelection.collapsed(
              offset: '${plan.price}'.length,
            ),
          decoration: InputDecoration(labelText: daycare ? '每筆價格' : '價格'),
          onChanged: (String value) {
            final int price = int.tryParse(value) ?? 0;
            _updateSplitState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(price: price);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(price: price);
              }
            });
          },
        ),
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: plan.reports,
          decoration: InputDecoration(labelText: daycare ? '每筆回報幾場' : '每日回報幾場'),
          items: const <DropdownMenuItem<int>>[
            DropdownMenuItem<int>(value: 1, child: Text('1 場')),
            DropdownMenuItem<int>(value: 2, child: Text('2 場')),
            DropdownMenuItem<int>(value: 3, child: Text('3 場')),
          ],
          onChanged: (int? value) {
            if (value == null) {
              return;
            }
            _updateSplitState(() {
              if (daycare) {
                _daycarePaidPlan = _daycarePaidPlan.copyWith(reports: value);
              } else {
                _stayPaidPlan = _stayPaidPlan.copyWith(reports: value);
              }
            });
          },
        ),
        ..._sessionNameFields(
          plan.reports,
          daycare ? _daycareLabelControllers : _sessionLabelControllers,
        ),
      ],
    );
  }

  Widget _roomTypeQuotaEditor({bool daycare = false}) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ShopRoomService.instance.getRoomTypes(widget.shopId),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<Map<String, dynamic>>> snap,
          ) {
            final List<Map<String, dynamic>> types =
                snap.data ?? const <Map<String, dynamic>>[];
            if (types.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('尚未設定房型'),
              );
            }
            return Column(
              children: types.map((Map<String, dynamic> type) {
                final String id = (type['id'] ?? type['roomTypeId'] ?? '')
                    .toString();
                final String name = (type['name'] ?? id).toString();
                final DailyCareOfferQuota? quota = daycare
                    ? _daycareOfferQuotas[id]
                    : _stayOfferQuotas[id];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name),
                  subtitle: Text(
                    quota == null || !quota.configured
                        ? '尚未設定場次，下單時無法使用此房型照護回報'
                        : '每天 ${quota.reports} 場：${quota.resolvedLabels().join('、')}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      int reports = quota?.reports ?? 1;
                      final List<TextEditingController> names =
                          List<TextEditingController>.generate(
                            3,
                            (int index) => TextEditingController(
                              text:
                                  quota != null &&
                                      index < quota.sessionLabels.length
                                  ? quota.sessionLabels[index]
                                  : '',
                            ),
                          );
                      final bool? ok = await showDialog<bool>(
                        context: context,
                        builder: (BuildContext context) {
                          return AlertDialog(
                            title: Text('$name 場次'),
                            content: StatefulBuilder(
                              builder:
                                  (BuildContext context, StateSetter setLocal) {
                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        DropdownButtonFormField<int>(
                                          isExpanded: true,
                                          initialValue: reports,
                                          decoration: const InputDecoration(
                                            labelText: '每天回報幾場',
                                          ),
                                          items: const <DropdownMenuItem<int>>[
                                            DropdownMenuItem<int>(
                                              value: 1,
                                              child: Text('1 場'),
                                            ),
                                            DropdownMenuItem<int>(
                                              value: 2,
                                              child: Text('2 場'),
                                            ),
                                            DropdownMenuItem<int>(
                                              value: 3,
                                              child: Text('3 場'),
                                            ),
                                          ],
                                          onChanged: (int? value) {
                                            setLocal(() {
                                              reports = value ?? 1;
                                            });
                                          },
                                        ),
                                        for (int i = 0; i < reports; i++)
                                          TextField(
                                            controller: names[i],
                                            decoration: InputDecoration(
                                              labelText: '第 ${i + 1} 場名稱',
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                            ),
                            actions: <Widget>[
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('套用草稿'),
                              ),
                            ],
                          );
                        },
                      );
                      if (ok == true) {
                        _updateSplitState(() {
                          final DailyCareOfferQuota next = DailyCareOfferQuota(
                            configured: true,
                            reports: reports,
                            sessionLabels: List<String>.generate(
                              reports,
                              (int i) => names[i].text.trim(),
                            ),
                          );
                          if (daycare) {
                            _daycareOfferQuotas[id] = next;
                          } else {
                            _stayOfferQuotas[id] = next;
                          }
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            );
          },
    );
  }

  Widget _buildDaycareRuleCard() {
    return _SettingCard(
      title: '安親回報規則',
      subtitle: '顯示為每筆安親回報次數。全店安親關閉時會隱藏此區，不會清除資料。',
      trailing: _EnableSwitch(
        label: '啟用',
        value: _daycareEnabled,
        switchKey: const Key('daycare-report-enabled'),
        onChanged: (bool value) {
          _updateSplitState(() {
            _daycareEnabled = value;
          });
        },
      ),
      dimmed: !_daycareEnabled,
      child: Column(
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('每筆安親服務於服務當日提供回報。', style: TextStyle(height: 1.4)),
          ),
          const SizedBox(height: 8),
          if (_daycareModeIncompatible)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                DailyCareSettingService.incompatibleDaycareReportMessage,
                style: TextStyle(color: Color(0xFFB42318), height: 1.4),
              ),
            ),
          _modeSelector(
            value: _daycareReportMode,
            onChanged: (String value) {
              _updateSplitState(() {
                _daycareReportMode = value;
              });
            },
            daycare: true,
            allowByOffer: _daycareRoomBased,
          ),
          if (_daycareReportMode ==
              DailyCareReportMode.includedFixed) ...<Widget>[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _daycareSessionCount,
              decoration: const InputDecoration(labelText: '每筆回報幾場'),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 1, child: Text('1 場')),
                DropdownMenuItem<int>(value: 2, child: Text('2 場')),
                DropdownMenuItem<int>(value: 3, child: Text('3 場')),
              ],
              onChanged: (int? value) {
                if (value == null) {
                  return;
                }
                _updateSplitState(() {
                  _daycareSessionCount = value;
                  _syncDaycareLabelControllers(_daycareSessionCount);
                });
              },
            ),
            ..._sessionNameFields(
              _daycareSessionCount,
              _daycareLabelControllers,
            ),
          ],
          if (_daycareRoomBased &&
              _daycareReportMode == DailyCareReportMode.includedByOffer)
            _roomTypeQuotaEditor(daycare: true),
          if (_daycareReportMode == DailyCareReportMode.paidAddon)
            _paidPlanEditor(daycare: true),
        ],
      ),
    );
  }

  Widget _buildSessionCard() {
    return _SettingCard(
      title: '每天填寫次數',
      subtitle: '每個房間每天填寫一份或多份紀錄。紀錄仍以順序辨識，改名稱不會影響舊紀錄。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 1, label: Text('1 次')),
              ButtonSegment<int>(value: 2, label: Text('2 次')),
              ButtonSegment<int>(value: 3, label: Text('3 次')),
            ],
            selected: <int>{_sessionCount},
            onSelectionChanged: (Set<int> values) {
              if (values.isEmpty) return;

              _updateSplitState(() {
                _sessionCount = values.first;
                _syncSessionLabelControllers(_sessionCount);
              });
            },
          ),
          const SizedBox(height: 16),
          Text(
            _shopDaycareOn ? '照護紀錄名稱（第 1～3 個名稱同時給安親回報使用）' : '照護紀錄名稱',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (int index = 0; index < 3; index++) ...<Widget>[
            TextField(
              controller: _sessionLabelControllers[index],
              maxLength: DailyCareJournalTheme.sessionLabelMaxLength,
              decoration: InputDecoration(
                labelText: '照護 ${index + 1}',
                hintText: DailyCareSettingModel.fallbackSessionLabel(index),
                border: const OutlineInputBorder(),
                counterText: '',
              ),
            ),
            if (index < 2) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
