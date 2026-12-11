part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPagePersistence on _DailyCareSettingPageState {
  Future<bool> _save({
    String successMessage = '每日照護紀錄設定已儲存',
    DailyCareSettingSection section = DailyCareSettingSection.all,
  }) async {
    if (_saving) return false;

    if (_enabled && _enabledFields.isEmpty && _tabIndex == 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請至少選擇一個照護紀錄欄位')));
      return false;
    }

    final String? labelError = _sessionLabelValidationMessage();
    if (labelError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(labelError)));
      return false;
    }

    final DailyCareSettingModel setting = _draftSetting();
    final DailyCareSettingSection resolvedSection =
        section == DailyCareSettingSection.all
        ? _sectionForTab(_tabIndex)
        : section;
    final bool rulesSection =
        resolvedSection == DailyCareSettingSection.rules ||
        resolvedSection == DailyCareSettingSection.all;
    if (rulesSection && !_daycarePricingReady) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('正在確認安親收費方式，請稍後再儲存')));
      return false;
    }
    if (rulesSection &&
        DailyCareSettingService.daycareReportModeIncompatible(
          setting: setting,
          daycareRoomBased: _daycareRoomBased,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            DailyCareSettingService.incompatibleDaycareReportMessage,
          ),
        ),
      );
      return false;
    }

    _updateSplitState(() {
      _saving = true;
    });

    try {
      final Future<void> Function({
        required DailyCareSettingModel setting,
        required int? expectedRevision,
        required DailyCareSettingSection section,
      })?
      saveOverride = widget.saveOverride;
      if (saveOverride != null) {
        await saveOverride(
          setting: setting,
          expectedRevision: _loaded.revision,
          section: resolvedSection,
        );
        if (mounted) {
          _updateSplitState(() {
            _loaded = setting.copyWith(revision: _loaded.revision + 1);
          });
        }
      } else {
        await DailyCareSettingService.instance.saveSetting(
          shopId: widget.shopId,
          setting: setting,
          expectedRevision: _loaded.revision,
          section: resolvedSection,
          daycareRoomBased: _daycareRoomBased,
        );
        final DailyCareSettingModel stored = await DailyCareSettingService
            .instance
            .getSetting(widget.shopId);
        if (mounted) {
          _updateSplitState(() {
            _loaded = stored;
          });
        }
      }

      if (!mounted) return true;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
      return true;
    } catch (e, stack) {
      DailyCareSaveErrorProbe.debugLog(
        'DailyCareSetting page save failed '
        'section=$resolvedSection expectedRevision=${_loaded.revision}',
        e,
        stack,
      );
      if (!mounted) return false;
      final String message = DailyCareSettingSaveException.fromError(e).message;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return false;
    } finally {
      if (mounted) {
        _updateSplitState(() {
          _saving = false;
        });
      }
    }
  }

  DailyCareSettingSection _sectionForTab(int index) {
    switch (index) {
      case 1:
        return DailyCareSettingSection.content;
      case 2:
        return DailyCareSettingSection.appearance;
      default:
        return DailyCareSettingSection.rules;
    }
  }

  Map<String, dynamic> _paidPlanRules(DailyCarePaidPlan plan) {
    // 場次名稱由共用名稱欄位比對，避免舊資料未存方案名稱而誤報變更。
    return Map<String, dynamic>.from(plan.toMap())..remove('sessionLabels');
  }

  bool _sectionDirty(int index) {
    final DailyCareSettingModel draft = _draftSetting();
    switch (_sectionForTab(index)) {
      case DailyCareSettingSection.rules:
        return draft.enabled != _loaded.enabled ||
            draft.sessionCount != _loaded.sessionCount ||
            draft.toMap()['sessionLabels'].toString() !=
                _loaded.toMap()['sessionLabels'].toString() ||
            draft.stayReportMode != _loaded.stayReportMode ||
            _paidPlanRules(draft.stayPaidPlan).toString() !=
                _paidPlanRules(_loaded.stayPaidPlan).toString() ||
            draft.daycareEnabled != _loaded.daycareEnabled ||
            draft.daycareReportMode != _loaded.daycareReportMode ||
            draft.photoEnabled != _loaded.photoEnabled;
      case DailyCareSettingSection.content:
        return draft.enabledFields.toString() !=
                _loaded.enabledFields.toString() ||
            draft.customFields.map((e) => e.toMap()).toList().toString() !=
                _loaded.customFields.map((e) => e.toMap()).toList().toString();
      case DailyCareSettingSection.appearance:
        return DailyCareAppearancePreset.appearanceSignature(draft) !=
            DailyCareAppearancePreset.appearanceSignature(_loaded);
      case DailyCareSettingSection.all:
        return true;
    }
  }

  Future<void> _requestTab(int next) async {
    if (next == _tabIndex) {
      return;
    }
    if (!_sectionDirty(_tabIndex)) {
      _updateSplitState(() {
        _tabIndex = next;
      });
      return;
    }
    final String? action = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('有尚未儲存的變更'),
          content: const Text('要先儲存目前分頁，還是放棄變更再前往？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('放棄變更並前往'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('儲存並前往'),
            ),
          ],
        );
      },
    );
    if (action == 'save') {
      final bool ok = await _save(section: _sectionForTab(_tabIndex));
      if (ok && mounted) {
        _updateSplitState(() {
          _tabIndex = next;
        });
      }
    } else if (action == 'discard') {
      await _loadSetting();
      if (mounted) {
        _updateSplitState(() {
          _tabIndex = next;
        });
      }
    }
  }

  Future<bool> _onLeaveEditor() async {
    if (!_sectionDirty(_tabIndex)) {
      return true;
    }
    final String? action = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('有尚未儲存的變更'),
          content: const Text('離開前要儲存、放棄，還是繼續編輯？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('繼續編輯'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('放棄變更'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('儲存'),
            ),
          ],
        );
      },
    );
    if (action == 'save') {
      return _save(section: _sectionForTab(_tabIndex));
    }
    return action == 'discard';
  }
}
