import '../../../core/widgets/daily_care_editable_photo.dart';
import '../../../core/models/daily_care_photo_composition.dart';
import '../../../core/widgets/daily_care_photo_composer.dart';
import '../../../core/models/daily_care_condition_tone.dart';
import '../../../core/widgets/daily_care_condition_text.dart';
import '../../../core/models/daily_care_journal_snapshot.dart';
import '../../../core/models/booking_care_entry_policy.dart';
// 檔案名稱：lib/features/room/widgets/daily_care_record_editor.dart
// 功能說明：一房一天一場的共同照護紀錄填寫內容（可重用）。
// 🐾 由 DailyCareRecordEditPage 整頁包裝，也可嵌入桌機每日回報右側面板。
// 室內溫度、室內濕度為固定必填欄位，
// 其他照護項目依店主「每日照護紀錄設定」決定是否顯示。

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/daily_care_entitlement.dart';
import '../../../core/models/daily_care_journal_layout.dart';
import '../../../core/models/daily_care_photo_model.dart';
import '../../../core/models/daily_care_record_model.dart';
import '../../../core/models/daily_care_setting_model.dart';
import '../../../core/models/daily_care_stay_info.dart';
import '../../../core/models/daily_care_date_helper.dart';
import '../../../core/widgets/daily_care_card_surface.dart';
import '../../../core/services/daily_care_photo_function_service.dart';
import '../../../core/services/daily_care_photo_service.dart';
import '../../../core/services/daily_care_photo_upload_service.dart';
import '../../../core/services/daily_care_record_service.dart';
import '../../../core/services/daily_care_report_eligibility.dart';
import '../../../core/services/daily_care_report_write_access.dart';
import '../../../core/services/daily_care_setting_service.dart';
import '../../../core/widgets/daily_care_illustrations.dart';
import '../../../core/widgets/daily_care_medication_summary.dart';
import '../../../core/widgets/daily_care_journal_renderer.dart';
import 'daily_care_pet_reports.dart';

class DailyCareRecordEditor extends StatefulWidget {
  const DailyCareRecordEditor({
    super.key,
    required this.shopId,
    required this.bookingId,
    required this.roomId,
    required this.customFields,
    required this.roomName,
    required this.recordDate,
    required this.sessionIndex,
    required this.sessionName,
    required this.enabledFields,
    required this.photoEnabled,
    this.serviceType = DailyCareServiceTypes.accommodation,
    this.petIds = const <String>[],
    this.entitlement,
    this.readOnly = false,
    this.padding = const EdgeInsets.all(16),
    this.showHeaderCard = true,
    this.showTaskSummary = true,
    this.onSaved,
    this.initialSetting,
    this.initialStay,
    this.photosOverride,
    this.pickPhotoOverride,
  });

  final String shopId;
  final String bookingId;
  final String roomId;
  final String roomName;
  final DateTime recordDate;
  final bool photoEnabled;
  final int sessionIndex;
  final String sessionName;
  final List<DailyCareCustomField> customFields;

  /// 店主在「每日照護紀錄設定」勾選的自選欄位。
  ///
  /// 室內溫度、室內濕度不在這裡，
  /// 因為兩者為系統固定必填欄位。
  final List<String> enabledFields;
  final String serviceType;
  final List<String> petIds;
  final DailyCareEntitlement? entitlement;
  final bool readOnly;

  final EdgeInsets padding;

  /// 嵌入右側面板時可關閉頁首卡片，避免資訊重複。
  final bool showHeaderCard;

  /// Dedicated daily-care dialogs omit the separate medication/service worklist.
  final bool showTaskSummary;

  /// 儲存成功後的回呼。
  ///
  /// 沒有傳入時沿用整頁流程：直接 Navigator.pop(context, true)。
  final VoidCallback? onSaved;

  @visibleForTesting
  final DailyCareSettingModel? initialSetting;
  @visibleForTesting
  final DailyCareStayInfo? initialStay;
  @visibleForTesting
  final Stream<List<DailyCarePhotoModel>>? photosOverride;
  @visibleForTesting
  final Future<Uint8List?> Function()? pickPhotoOverride;

  @override
  State<DailyCareRecordEditor> createState() => _DailyCareRecordEditorState();
}

class _DailyCareRecordEditorState extends State<DailyCareRecordEditor> {
  bool _loading = true;
  bool _saving = false;
  String? _saveError;
  bool _locked = false;
  bool _dateRestricted = false;
  static const _dateRestrictionMessage =
      '尚未到這場回報日期（台灣時間）。入住中可補填已過日期的回報，辦理退房或結清後整筆鎖定。';
  bool _hasMultiplePets = false;
  DailyCareStayInfo _previewStay = const DailyCareStayInfo(
    roomName: '',
    pets: [],
  );
  String _previewShopName = '';
  DailyCareRecordModel? _loadedRecord;
  Stream<List<DailyCarePhotoModel>>? _photoStream;
  DailyCareSettingModel _setting = const DailyCareSettingModel();

  bool _uploadingPhoto = false;
  final List<Uint8List> _pendingPhotos = <Uint8List>[];
  final Map<Uint8List, String> _draftPhotoIds = {};
  final Map<String, String> _uploadedPhotoIds = {};
  int _nextDraftPhotoId = 0;
  String _draftId(Uint8List bytes) => _draftPhotoIds.putIfAbsent(
    bytes,
    () => 'local-draft-${_nextDraftPhotoId++}',
  );
  List<DailyCarePhotoModel> _compositionPhotos(
    List<DailyCarePhotoModel> uploaded,
  ) => [
    ...uploaded,
    for (final bytes in _pendingPhotos)
      if (!uploaded.any((p) => p.id == _uploadedPhotoIds[_draftId(bytes)]))
        DailyCarePhotoModel(
          id: _uploadedPhotoIds[_draftId(bytes)] ?? _draftId(bytes),
          shopId: widget.shopId,
          bookingId: widget.bookingId,
          roomId: widget.roomId,
          roomName: widget.roomName,
          recordDate: widget.recordDate,
          sessionIndex: widget.sessionIndex,
          sessionName: widget.sessionName,
          previewUrl: '',
          previewStoragePath: '',
          dailyCareRecordId: _dailyCareRecordId,
          localBytes: bytes,
          createdAt: null,
        ),
  ];
  Future<void> _arrangePhotos(List<DailyCarePhotoModel> uploaded) async {
    final result = await Navigator.of(context).push<DailyCarePhotoComposition>(
      MaterialPageRoute(
        builder: (_) => DailyCarePhotoComposer(
          photos: _compositionPhotos(uploaded),
          initial: DailyCarePhotoComposition.decode(
            _values[DailyCarePhotoComposition.key],
          ).remap(_uploadedPhotoIds),
          storybook:
              DailyCareJournalSnapshot.resolve(
                _setting,
                _loadedRecord,
              ).journalTemplate ==
              'storybook',
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _values[DailyCarePhotoComposition.key] = result.encode());
  }

  int _uploadedPendingCount = 0;

  final ImagePicker _imagePicker = ImagePicker();

  /// 店主自選欄位的實際填寫值。
  final Map<String, String> _values = <String, String>{};

  final Map<String, TextEditingController> _customTextControllers =
      <String, TextEditingController>{};

  /// 🌡️ 固定必填：室內溫度
  final TextEditingController _temperatureController = TextEditingController();

  /// 💧 固定必填：室內濕度
  final TextEditingController _humidityController = TextEditingController();

  /// 整房概況
  final TextEditingController _generalNoteController = TextEditingController();

  String get _dailyCareRecordId {
    return DailyCareRecordService.recordId(
      bookingId: widget.bookingId,
      recordDate: widget.recordDate,
      sessionIndex: widget.sessionIndex,
    );
  }

  static const Map<String, String> _labels = <String, String>{
    'water': '飲水',
    'dryFood': '飼料',
    'wetFood': '罐頭',
    'snack': '零食',
    'stool': '大便',
    'urine': '尿尿',
    'wandToy': '逗貓棒',
    'scratchBoard': '貓抓板',
    'jumpPlatform': '貓跳台',
    'toyBall': '玩具球',
    'catHouse': '貓屋',
    'catnip': '貓薄荷',
    'silverVine': '木天蓼',
    'catGrass': '貓草',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _temperatureController.dispose();
    _humidityController.dispose();
    _generalNoteController.dispose();

    for (final TextEditingController controller
        in _customTextControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  Future<void> _load() async {
    if (widget.initialSetting != null) {
      _setting = widget.initialSetting!;
      _previewStay =
          widget.initialStay ??
          DailyCareStayInfo(roomName: widget.roomName, pets: const []);
      _locked = widget.readOnly;
      setState(() => _loading = false);
      return;
    }
    try {
      _setting = await DailyCareSettingService.instance.getSetting(
        widget.shopId,
      );
    } catch (_) {
      _setting = const DailyCareSettingModel();
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> bookingSnap =
          await FirebaseFirestore.instance
              .collection('bookings')
              .doc(widget.bookingId)
              .get();
      final booking = bookingSnap.data();
      _previewStay = DailyCareStayInfo.fromBookingMap(
        booking ?? {},
        fallbackRoomName: widget.roomName,
      );
      _previewShopName = (booking?['shopName'] ?? '').toString();
      final pets = booking?['pets'];
      final ids = booking?['petIds'];
      _hasMultiplePets =
          (pets is List && pets.length > 1) ||
          (ids is List && ids.length > 1) ||
          widget.petIds.length > 1;
      _dateRestricted = !BookingCareEntryPolicy.fromBooking(
        booking,
      ).canFillDailyReport(widget.recordDate);
      _locked =
          widget.readOnly ||
          _dateRestricted ||
          !DailyCareReportWriteAccess.canWrite(booking);
    } catch (_) {
      _locked = widget.readOnly;
    }
    try {
      await _loadExistingRecord();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('讀取照護資料失敗：$e')));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  /// 讀取目前場次已存在的照護紀錄。
  ///
  /// 如果員工之前已經填過，
  /// 再次進入「查看 / 修改」時會自動帶回原本資料。
  Future<void> _loadExistingRecord() async {
    final DailyCareRecordModel? record = await DailyCareRecordService.instance
        .getRecord(
          shopId: widget.shopId,
          bookingId: widget.bookingId,
          recordDate: widget.recordDate,
          sessionIndex: widget.sessionIndex,
        );

    if (record == null) return;
    _loadedRecord = record;

    for (final MapEntry<String, dynamic> entry in record.values.entries) {
      switch (entry.key) {
        case 'temperature':
          _temperatureController.text = entry.value?.toString() ?? '';
          break;

        case 'humidity':
          _humidityController.text = entry.value?.toString() ?? '';
          break;

        case 'generalNote':
          _generalNoteController.text = entry.value?.toString() ?? '';
          break;

        default:
          final DailyCareCustomField? customField = _findCustomField(entry.key);

          if (customField?.inputType == 'text') {
            final TextEditingController controller = _customTextControllers
                .putIfAbsent(entry.key, () => TextEditingController());

            controller.text = entry.value?.toString() ?? '';
          } else {
            _values[entry.key] = entry.value?.toString() ?? '';
          }

          break;
      }
    }
  }

  Future<void> _confirmDeletePhoto(DailyCarePhotoModel photo) async {
    if (_locked) {
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('刪除照護照片'),
          content: const Text('確定要刪除這張照片嗎？\n刪除後無法復原。'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('刪除'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await DailyCarePhotoService.instance.deletePhoto(photo);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('照片已刪除')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('刪除照片失敗：$e')));
    }
  }

  Future<void> _pickPendingPhoto(List<DailyCarePhotoModel> photos) async {
    final uploadedCount = photos.length;
    if (_locked || _uploadingPhoto) return;
    final int remaining =
        DailyCarePhotoService.maxPhotosPerSession -
        uploadedCount -
        _pendingPhotos.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('此場最多 3 張照片')));
      return;
    }

    try {
      final List<Uint8List> selected = <Uint8List>[];
      int selectedCount = 0;
      if (widget.pickPhotoOverride != null) {
        final bytes = await widget.pickPhotoOverride!();
        if (bytes != null) selected.add(bytes);
        selectedCount = selected.length;
      } else {
        final files = await _imagePicker.pickMultiImage(imageQuality: 100);
        selectedCount = files.length;
        for (final file in files.take(remaining)) {
          selected.add(await file.readAsBytes());
        }
      }
      if (!mounted || selected.isEmpty) return;
      setState(() {
        _pendingPhotos.addAll(selected.take(remaining));
        _uploadedPendingCount = 0;
      });
      if (selectedCount > remaining) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('此場最多 3 張照片，已加入前 $remaining 張')));
      }
      if (!_usesInlineTemplate) await _arrangePhotos(photos);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('選擇照片失敗：$e')));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_locked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _dateRestricted
                ? _dateRestrictionMessage
                : DailyCareReportWriteAccess.lockedMessage,
          ),
        ),
      );
      return;
    }

    final DailyCareEntitlement? entitlement = widget.entitlement;
    if (entitlement != null &&
        !DailyCareReportEligibility.isEntitled(entitlement)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('本訂單未包含每日照護回報')));
      return;
    }

    final String temperatureText = _temperatureController.text.trim();

    final String humidityText = _humidityController.text.trim();

    // 🌡️💧 固定必填
    if (temperatureText.isEmpty || humidityText.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請填寫室內溫度與室內濕度')));
      return;
    }

    final double? temperatureValue = double.tryParse(temperatureText);

    final double? humidityValue = double.tryParse(humidityText);

    if (temperatureValue == null || humidityValue == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('溫度與濕度請輸入正確數字')));
      return;
    }

    if (humidityValue < 0 || humidityValue > 100) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('室內濕度請輸入 0～100')));
      return;
    }

    if (_pendingPhotos.isNotEmpty) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('確認送出此場回報'),
            content: Text(
              '將新選 ${_pendingPhotos.length} 張照片上傳。已存在的照片不會重複上傳或刪除。',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('再檢查'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('確認送出'),
              ),
            ],
          );
        },
      );
      if (confirmed != true) {
        return;
      }
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });

    try {
      final Map<String, dynamic> values = Map<String, dynamic>.from(_values);
      if (_usesInlineTemplate) values['_templateLayoutVersion'] = 2;

      for (final DailyCareCustomField field in widget.customFields) {
        if (field.inputType != 'text') {
          continue;
        }

        final String value =
            _customTextControllers[field.id]?.text.trim() ?? '';

        if (value.isEmpty) {
          values.remove(field.id);
        } else {
          values[field.id] = value;
        }
      }

      // 🌡️ 系統固定欄位
      values['temperature'] = temperatureValue;

      // 💧 系統固定欄位
      values['humidity'] = humidityValue;

      // 📝 整房概況由店主決定是否啟用
      if (widget.enabledFields.contains('generalNote')) {
        values['generalNote'] = _generalNoteController.text.trim();
      } else {
        values.remove('generalNote');
      }

      final User? user = FirebaseAuth.instance.currentUser;

      final String? operatorName = user?.displayName?.trim().isNotEmpty == true
          ? user!.displayName!.trim()
          : user?.email?.trim();

      if (_pendingPhotos.isNotEmpty) {
        if (mounted) {
          setState(() {
            _uploadingPhoto = true;
          });
        }
        if (_uploadedPendingCount > _pendingPhotos.length) {
          _uploadedPendingCount = 0;
        }
        final List<Uint8List> queue = List<Uint8List>.from(_pendingPhotos);
        for (int index = _uploadedPendingCount; index < queue.length; index++) {
          final uploadedId = await DailyCarePhotoUploadService.instance
              .uploadPhoto(
                originalBytes: queue[index],
                shopId: widget.shopId,
                bookingId: widget.bookingId,
                roomId: widget.roomId,
                roomName: widget.roomName,
                recordDate: widget.recordDate,
                sessionIndex: widget.sessionIndex,
                sessionName: widget.sessionName,
                dailyCareRecordId: _dailyCareRecordId,
              );
          _uploadedPhotoIds[_draftId(queue[index])] = uploadedId;
          _uploadedPendingCount = index + 1;
        }
      }

      final List<DailyCarePhotoModel> photos = await DailyCarePhotoService
          .instance
          .streamRecordPhotos(
            bookingId: widget.bookingId,
            dailyCareRecordId: _dailyCareRecordId,
            recordDate: widget.recordDate,
            sessionIndex: widget.sessionIndex,
            roomId: widget.serviceType == DailyCareServiceTypes.daycare
                ? ''
                : widget.roomId,
            shopId: widget.shopId,
          )
          .first;
      final int photoCount = photos.length < _uploadedPendingCount
          ? _uploadedPendingCount
          : photos.length;

      if (values.containsKey(DailyCarePhotoComposition.key)) {
        values[DailyCarePhotoComposition.key] =
            DailyCarePhotoComposition.decode(
              values[DailyCarePhotoComposition.key],
            ).remap(_uploadedPhotoIds).encode();
      }
      await DailyCarePhotoFunctionService.instance.completeDailyCareReport(
        shopId: widget.shopId,
        bookingId: widget.bookingId,
        roomId: widget.roomId,
        roomName: widget.roomName,
        recordDate: widget.recordDate,
        sessionIndex: widget.sessionIndex,
        sessionName: widget.sessionName,
        serviceType: widget.serviceType,
        petIds: widget.petIds,
        values: values,
        dailyCareRecordId: _dailyCareRecordId,
        operatorName: operatorName ?? '',
        photoCount: photoCount,
      );

      final DailyCareRecordModel? saved = await DailyCareRecordService.instance
          .getRecord(
            shopId: widget.shopId,
            bookingId: widget.bookingId,
            recordDate: widget.recordDate,
            sessionIndex: widget.sessionIndex,
          );
      if (saved == null || !saved.countsAsCompleted) {
        throw StateError('回報內容沒有寫入，請再按一次確認完成');
      }

      _pendingPhotos.clear();
      _uploadedPendingCount = 0;

      if (!mounted) return;

      final VoidCallback? onSaved = widget.onSaved;
      if (onSaved == null) {
        Navigator.pop(context, true);
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('本場照護紀錄已完成')));
      onSaved();
    } catch (e) {
      if (!mounted) return;

      setState(
        () => _saveError = e is FirebaseException && e.code == 'unauthorized'
            ? '照片上傳被權限規則拒絕，請確認店家權限與 Storage 規則。所選照片仍保留，可修正後重試。'
            : '確認完成失敗：$e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingPhoto = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String dateText =
        '${widget.recordDate.year}/'
        '${widget.recordDate.month.toString().padLeft(2, '0')}/'
        '${widget.recordDate.day.toString().padLeft(2, '0')}';

    final Widget? quotaBanner = _entitlementBanner();

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        if (_saveError != null)
          MaterialBanner(
            content: Text(_saveError!),
            leading: const Icon(Icons.error_outline),
            actions: [
              TextButton(
                onPressed: () => setState(() => _saveError = null),
                child: const Text('關閉'),
              ),
            ],
          ),
        Expanded(
          child: ListView(
            padding: widget.padding,
            children: <Widget>[
              if (_usesInlineTemplate)
                _compactReportHeader(dateText, quotaBanner),
              if (!_usesInlineTemplate && widget.showHeaderCard)
                _headerCard(dateText),
              if (!_usesInlineTemplate && _hasMultiplePets)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.pets_outlined),
                    title: const Text('逐貓照護回報'),
                    subtitle: const Text('各自儲存草稿、發送給飼主'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openPetReports,
                  ),
                ),
              if (!_usesInlineTemplate && widget.showTaskSummary)
                StaffDailyCareMedicationSummary(
                  key: ValueKey(widget.bookingId),
                  bookingId: widget.bookingId,
                  recordDate: widget.recordDate,
                ),
              if (_locked) ...<Widget>[
                if (widget.showHeaderCard) const SizedBox(height: 12),
                _lockBanner(),
              ],
              if (!_usesInlineTemplate && quotaBanner != null) ...<Widget>[
                const SizedBox(height: 14),
                quotaBanner,
              ],

              const SizedBox(height: 14),

              if (_usesInlineTemplate)
                _inlineTemplateEditor()
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    final environment = _environmentCard();
                    final toilet = _illustratedSection(
                      cardKey: DailyCareJournalCardKeys.toilet,
                      title: '大小便狀況',
                      children: [
                        _choiceRow(
                          keyName: 'stool',
                          options: _fixedConditionOptions,
                        ),
                        _choiceRow(
                          keyName: 'urine',
                          options: _fixedConditionOptions,
                        ),
                      ],
                    );
                    if (constraints.maxWidth < 620) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [environment, toilet],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(child: environment),
                        Expanded(child: toilet),
                      ],
                    );
                  },
                ),

                if (_hasAny(<String>[
                  'water',
                  'dryFood',
                  'wetFood',
                  'snack',
                ])) ...<Widget>[
                  const SizedBox(height: 14),
                  _illustratedSection(
                    cardKey: DailyCareJournalCardKeys.food,
                    title: '生活狀況',
                    children: <Widget>[
                      if (_enabled('water'))
                        _choiceRow(
                          keyName: 'water',
                          options: _fixedConditionOptions,
                        ),
                      if (_enabled('dryFood'))
                        _choiceRow(
                          keyName: 'dryFood',
                          options: _fixedConditionOptions,
                        ),
                      if (_enabled('wetFood'))
                        _choiceRow(
                          keyName: 'wetFood',
                          options: _fixedConditionOptions,
                        ),
                      if (_enabled('snack'))
                        _choiceRow(
                          keyName: 'snack',
                          options: _fixedConditionOptions,
                        ),
                    ],
                  ),
                ],

                if (_hasAny(<String>[
                      'wandToy',
                      'scratchBoard',
                      'jumpPlatform',
                      'toyBall',
                      'catHouse',
                    ]) ||
                    _customFieldsByCategory('activity').isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  _illustratedSection(
                    cardKey: DailyCareJournalCardKeys.activity,
                    title: '活動與玩樂',
                    children: <Widget>[
                      for (final String key in <String>[
                        'wandToy',
                        'scratchBoard',
                        'jumpPlatform',
                        'toyBall',
                        'catHouse',
                      ])
                        if (_enabled(key))
                          _choiceRow(
                            keyName: key,
                            options: const <String>['無', '有'],
                          ),
                      for (final DailyCareCustomField field
                          in _customFieldsByCategory('activity'))
                        _customFieldWidget(field),
                    ],
                  ),
                ],

                if (_hasAny(<String>['catnip', 'silverVine', 'catGrass']) ||
                    _customFieldsByCategory('relax').isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  _illustratedSection(
                    cardKey: DailyCareJournalCardKeys.relax,
                    title: '放鬆與用品',
                    children: <Widget>[
                      for (final String key in <String>[
                        'catnip',
                        'silverVine',
                        'catGrass',
                      ])
                        if (_enabled(key))
                          _choiceRow(
                            keyName: key,
                            options: const <String>['無', '有'],
                          ),
                      for (final DailyCareCustomField field
                          in _customFieldsByCategory('relax'))
                        _customFieldWidget(field),
                    ],
                  ),
                ],

                if (_customFieldsByCategory('other').isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  _illustratedSection(
                    cardKey: 'other',
                    title: '其他紀錄',
                    children: <Widget>[
                      for (final DailyCareCustomField field
                          in _customFieldsByCategory('other'))
                        _customFieldWidget(field),
                    ],
                  ),
                ],
                if (widget.photoEnabled) ...<Widget>[
                  const SizedBox(height: 14),
                  _photoCard(),
                ],

                if (_enabled('generalNote')) ...<Widget>[
                  const SizedBox(height: 14),
                  _illustratedSection(
                    cardKey: DailyCareJournalCardKeys.generalNote,
                    title: '今日概況',
                    children: <Widget>[
                      TextField(
                        controller: _generalNoteController,
                        minLines: 4,
                        maxLines: 8,
                        maxLength: 1000,
                        decoration: const InputDecoration(
                          hintText: '例如：今天整體狀況穩定，進食正常，活動力良好...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
        if (!_locked)
          Material(
            color: colors.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(_saving ? '送出中…' : '儲存照護回報'),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _compactReportHeader(String dateText, Widget? quotaBanner) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0xFFE0E5EF)),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
          child: Row(
            children: [
              const Icon(Icons.pets_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${widget.roomName}・${widget.sessionName}  $dateText',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_hasMultiplePets)
                TextButton.icon(
                  onPressed: _openPetReports,
                  icon: const Icon(Icons.pets, size: 16),
                  label: const Text('逐貓回報', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ),
        ExpansionTile(
          key: const PageStorageKey('compact-care-report-info'),
          dense: true,
          visualDensity: VisualDensity.compact,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          title: const Text('回報資訊', style: TextStyle(fontSize: 12)),
          childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          children: [
            ?quotaBanner,
            if (_hasMultiplePets)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  '逐貓回報可各自存草稿、發送給飼主。',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            if (widget.showTaskSummary)
              StaffDailyCareMedicationSummary(
                key: ValueKey(widget.bookingId),
                bookingId: widget.bookingId,
                recordDate: widget.recordDate,
              ),
          ],
        ),
      ],
    ),
  );

  bool get _usesInlineTemplate =>
      const ['storybook', 'forest', 'magazine', 'bento', 'letter'].contains(
        DailyCareJournalSnapshot.resolve(
          _setting,
          _loadedRecord,
        ).journalTemplate,
      );

  Widget _inlineField(String key, String label, Widget child) {
    final type =
        _findCustomField(key)?.inputType ??
        DailyCareReportFormat.builtInInputType(key);
    if (key == 'temperature' || key == 'humidity' || type == 'text') {
      return InkWell(
        key: ValueKey('inline-field-$key'),
        onTap: _locked || _saving
            ? null
            : () async {
                final controller = key == 'temperature'
                    ? _temperatureController
                    : key == 'humidity'
                    ? _humidityController
                    : key == 'generalNote'
                    ? _generalNoteController
                    : _customTextControllers.putIfAbsent(
                        key,
                        () => TextEditingController(),
                      );
                final draft = TextEditingController(text: controller.text);
                final numeric = key == 'temperature' || key == 'humidity';
                final result = await showDialog<String>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(label.isEmpty ? '今日概況' : label),
                    content: TextField(
                      key: ValueKey('inline-input-$key'),
                      controller: draft,
                      autofocus: true,
                      keyboardType: numeric
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.multiline,
                      minLines: numeric ? 1 : 3,
                      maxLines: numeric ? 1 : 6,
                      maxLength: numeric
                          ? null
                          : key == 'generalNote'
                          ? 1000
                          : 500,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, draft.text),
                        child: const Text('套用'),
                      ),
                    ],
                  ),
                );
                if (result != null && mounted) {
                  setState(() => controller.text = result);
                }
              },
        child: child,
      );
    }
    final options = type == 'condition'
        ? const ['正常', '偏少', '偏多', '異常']
        : type == 'amount'
        ? const ['無', '少', '一般', '多']
        : const ['無', '有'];
    return PopupMenuButton<String>(
      key: ValueKey('inline-field-$key'),
      tooltip: '選擇$label',
      enabled: !_locked && !_saving,
      initialValue: _values[key],
      onSelected: (value) => setState(() => _values[key] = value),
      itemBuilder: (_) => [
        for (final option in options)
          PopupMenuItem(
            value: option,
            child: Text(
              option,
              style: TextStyle(color: DailyCareConditionTone.colorFor(option)),
            ),
          ),
      ],
      child: child,
    );
  }

  Widget _inlineTemplateEditor() => StreamBuilder<List<DailyCarePhotoModel>>(
    stream: _photoStream ??= _recordPhotoStream(),
    builder: (context, snapshot) {
      final uploaded = snapshot.data ?? const <DailyCarePhotoModel>[];
      return AnimatedBuilder(
        animation: Listenable.merge([
          _temperatureController,
          _humidityController,
          _generalNoteController,
          ..._customTextControllers.values,
        ]),
        builder: (context, _) {
          final values = <String, dynamic>{
            '_templateLayoutVersion': 2,
            ..._values,
            'temperature': _temperatureController.text,
            'humidity': _humidityController.text,
            'generalNote': _generalNoteController.text,
            for (final e in _customTextControllers.entries) e.key: e.value.text,
          };
          final rawComposition = DailyCarePhotoComposition.decode(
            _values[DailyCarePhotoComposition.key],
          ).remap(_uploadedPhotoIds);
          final photos = _compositionPhotos(uploaded);
          final arranged = rawComposition.arrange(photos);
          final composition = DailyCarePhotoComposition([
            for (final p in arranged) {...rawComposition.crop(p.id)},
            for (final p in photos.where(
              (p) => rawComposition.hidden.contains(p.id),
            ))
              {...rawComposition.crop(p.id)},
          ], rawComposition.hidden);
          values[DailyCarePhotoComposition.key] = composition.encode();
          final frames = arranged;
          final setting =
              DailyCareJournalSnapshot.resolve(
                _setting,
                _loadedRecord,
              ).copyWith(
                enabledFields: widget.enabledFields,
                customFields: widget.customFields,
              );
          final dateKey = DailyCareDateHelper.dateKey(widget.recordDate);
          final record = DailyCareRecordModel(
            id: _dailyCareRecordId,
            shopId: widget.shopId,
            bookingId: widget.bookingId,
            roomId: widget.roomId,
            roomName: widget.roomName,
            recordDate: widget.recordDate,
            sessionIndex: widget.sessionIndex,
            sessionName: widget.sessionName,
            values: values,
            petNotes: _loadedRecord?.petNotes ?? {},
            petReports: _loadedRecord?.petReports ?? {},
            photoCount: photos.length,
            createdAt: _loadedRecord?.createdAt,
            updatedAt: _loadedRecord?.updatedAt,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  '直接在模板內填寫；照片可拖曳取景，右上角可換圖。',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              if (snapshot.hasError) const Text('照片載入失敗，請稍後重試。'),
              if (widget.photoEnabled)
                Row(
                  children: [
                    const Text('顯示照片', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const ValueKey('inline-photo-count'),
                      value: arranged.length.clamp(0, 3),
                      items: [
                        for (var i = 0; i <= photos.length.clamp(0, 3); i++)
                          DropdownMenuItem(value: i, child: Text('$i 張')),
                      ],
                      onChanged: _locked || _saving
                          ? null
                          : (photoTotal) {
                              if (photoTotal == null) return;
                              final order = [
                                ...arranged,
                                ...photos.where(
                                  (p) => composition.hidden.contains(p.id),
                                ),
                              ];
                              setState(
                                () => _values[DailyCarePhotoComposition.key] =
                                    DailyCarePhotoComposition(
                                      [
                                        for (final p in order)
                                          {...composition.crop(p.id)},
                                      ],
                                      [
                                        for (final p in order.skip(photoTotal))
                                          p.id,
                                      ],
                                    ).encode(),
                              );
                            },
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _locked || _saving || _uploadingPhoto
                          ? null
                          : () => _pickPendingPhoto(uploaded),
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 18,
                      ),
                      label: const Text('加入照片'),
                    ),
                  ],
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: DailyCareJournalRenderer(
                  setting: setting,
                  stay: _previewStay,
                  dateKeys: [dateKey],
                  selectedDateKey: dateKey,
                  sessionTabs: [
                    DailyCareJournalSessionTab(
                      sessionIndex: widget.sessionIndex,
                      sessionName: widget.sessionName,
                    ),
                  ],
                  selectedSessionIndex: widget.sessionIndex,
                  record: record,
                  fallbackRoomName: widget.roomName,
                  photos: widget.photoEnabled ? frames : const [],
                  photosBoundToSelectedRecord: true,
                  showPhotoSection: widget.photoEnabled,
                  shopName: _previewShopName,
                  isDaycare:
                      widget.serviceType == DailyCareServiceTypes.daycare,
                  editFieldBuilder: _inlineField,
                  editPhotoBuilder: (context, photo, index, ratio) =>
                      DailyCareEditablePhoto(
                        key: ValueKey('inline-photo-frame-$index'),
                        photo: photo,
                        crop: composition.crop(photo.id),
                        enabled: !_locked && !_saving && !_uploadingPhoto,
                        menuItems: [
                          const PopupMenuItem(
                            value: 'add',
                            child: Text('從相簿加入照片'),
                          ),
                          for (var i = 0; i < photos.length; i++)
                            PopupMenuItem(
                              value: photos[i].id,
                              child: Text('使用照片 ${i + 1}'),
                            ),
                          if (!photo.id.startsWith('empty-slot-'))
                            const PopupMenuItem(
                              value: 'hide',
                              child: Text('不顯示這張'),
                            ),
                          if (!photo.id.startsWith('empty-slot-'))
                            const PopupMenuItem(
                              value: 'reset',
                              child: Text('重設取景'),
                            ),
                        ],
                        onSelect: (choice) {
                          if (choice == 'add') {
                            _pickPendingPhoto(uploaded);
                            return;
                          }
                          if (choice == 'reset') {
                            _setInlineCrop(composition, {
                              'id': photo.id,
                              'zoom': 1.0,
                              'x': 0.0,
                              'y': 0.0,
                            });
                            return;
                          }
                          final order = arranged.map((p) => p.id).toList();
                          final hidden = composition.hidden.toSet();
                          if (choice == 'hide') {
                            order.remove(photo.id);
                            hidden.add(photo.id);
                          } else {
                            hidden.remove(choice);
                            final old = order.indexOf(choice);
                            if (old >= 0 && index < order.length) {
                              final id = order[index];
                              order[index] = choice;
                              order[old] = id;
                            } else {
                              order.remove(choice);
                              order.insert(
                                index.clamp(0, order.length),
                                choice,
                              );
                            }
                          }
                          setState(
                            () => _values[DailyCarePhotoComposition.key] =
                                DailyCarePhotoComposition([
                                  for (final id in order)
                                    {...composition.crop(id)},
                                  for (final id in hidden)
                                    {...composition.crop(id)},
                                ], hidden.toList()).encode(),
                          );
                        },
                        onCrop: (crop) => _setInlineCrop(composition, crop),
                      ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
  void _setInlineCrop(
    DailyCarePhotoComposition composition,
    Map<String, dynamic> crop,
  ) => setState(() {
    _values[DailyCarePhotoComposition.key] = DailyCarePhotoComposition([
      for (final slot in composition.slots)
        if (slot['id'] == crop['id']) {...crop} else {...slot},
      if (!composition.slots.any((slot) => slot['id'] == crop['id'])) crop,
    ], composition.hidden).encode();
  });

  Future<void> _openPetReports() async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660, maxHeight: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('逐貓照護回報'),
                trailing: IconButton(
                  tooltip: '關閉',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              Flexible(
                child: DailyCarePetReports(
                  readOnly: _locked,
                  request: (action) =>
                      DailyCarePhotoFunctionService.instance.managePetReport(
                        shopId: widget.shopId,
                        bookingId: widget.bookingId,
                        roomId: widget.roomId,
                        roomName: widget.roomName,
                        recordDate: widget.recordDate,
                        sessionIndex: widget.sessionIndex,
                        sessionName: widget.sessionName,
                        action: action,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lockBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEEE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _dateRestricted
            ? _dateRestrictionMessage
            : DailyCareReportWriteAccess.lockedMessage,
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _headerCard(String dateText) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.pets_outlined, size: 32, color: Color(0xFF3D6F9F)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${widget.roomName}・${widget.sessionName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(dateText, style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _entitlementBanner() {
    final DailyCareEntitlement? entitlement = widget.entitlement;
    if (entitlement == null || entitlement.finalReports < 1) {
      return null;
    }
    final int total = entitlement.finalReports;
    final int current = widget.sessionIndex + 1;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '本日第 $current／$total 場：${widget.sessionName}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '基本包含：${entitlement.baseReports} 場',
            style: const TextStyle(color: Colors.black54),
          ),
          if (entitlement.addonReports > 0) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              '加購增加：${entitlement.addonReports} 場・${entitlement.addonName}',
              style: const TextStyle(color: Colors.black54),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            '本日應回報：$total 場',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  /// 🌡️💧 固定環境紀錄
  DailyCareJournalCardLayout _layoutOf(String key) {
    return _setting.resolvedJournalCards[key] ??
        DailyCareJournalCardLayout(key: key, order: 99);
  }

  Widget _illustratedSection({
    required String cardKey,
    required String title,
    required List<Widget> children,
    Widget? trailing,
  }) {
    final DailyCareJournalCardLayout layout = _layoutOf(cardKey);
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    return DailyCareIllustratedShell(
      layout: layout,
      title: title,
      fill: fill,
      ink: ink,
      trailing: trailing,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink, fontSize: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _environmentCard() {
    final DailyCareJournalCardLayout layout = _layoutOf(
      DailyCareJournalCardKeys.environment,
    );
    final Color fill = DailyCareJournalThemeTokens.fillOf(layout.colorKey);
    final Color ink = DailyCareInk.of(
      layout: layout,
      fill: fill,
      colors: Theme.of(context).colorScheme,
    );
    final InputDecorationTheme inputTheme = InputDecorationTheme(
      labelStyle: TextStyle(color: ink.withValues(alpha: 0.78)),
      hintStyle: TextStyle(color: ink.withValues(alpha: 0.45)),
      suffixStyle: TextStyle(color: ink),
    );
    return DailyCareIllustratedShell(
      layout: layout,
      title: '環境狀況',
      fill: fill,
      ink: ink,
      trailing: Text(
        '必填',
        style: TextStyle(fontSize: 12, color: ink, fontWeight: FontWeight.w700),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(inputDecorationTheme: inputTheme),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '每一場照護紀錄都需要填寫目前房間的溫度與濕度。',
              style: TextStyle(
                fontSize: 12,
                color: ink.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _temperatureController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: TextStyle(color: ink, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: '溫度',
                hintText: '例如 28',
                suffixText: '°C',
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(10),
                  child: DailyCareSvgIcon(
                    asset: DailyCareIllustrations.environment,
                    color: ink,
                    size: 20,
                  ),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _humidityController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: TextStyle(color: ink, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: '濕度',
                hintText: '例如 60',
                suffixText: '%',
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(10),
                  child: DailyCareSvgIcon(
                    asset: DailyCareIllustrations.humidity,
                    color: ink,
                    size: 20,
                  ),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 讀取本場照片。Firebase 尚未就緒時回空清單，避免整個面板失敗。
  Stream<List<DailyCarePhotoModel>> _recordPhotoStream() {
    if (widget.photosOverride != null) return widget.photosOverride!;
    final String roomFilter =
        widget.serviceType == DailyCareServiceTypes.daycare
        ? ''
        : widget.roomId;
    try {
      return DailyCarePhotoService.instance.streamRecordPhotos(
        bookingId: widget.bookingId,
        dailyCareRecordId: _dailyCareRecordId,
        recordDate: widget.recordDate,
        sessionIndex: widget.sessionIndex,
        roomId: roomFilter,
        shopId: widget.shopId,
      );
    } catch (_) {
      return Stream<List<DailyCarePhotoModel>>.value(
        const <DailyCarePhotoModel>[],
      );
    }
  }

  Widget _photoCard() {
    return StreamBuilder<List<DailyCarePhotoModel>>(
      stream: _photoStream ??= _recordPhotoStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('daily care photos stream error: ${snapshot.error}');
          return _illustratedSection(
            cardKey: DailyCareJournalCardKeys.photos,
            title: '照護照片',
            children: const <Widget>[Text('照片讀取失敗，請重新整理後再試')],
          );
        }
        final List<DailyCarePhotoModel> photos =
            snapshot.data ?? <DailyCarePhotoModel>[];

        final int uploadedCount = photos.length;
        final int currentCount = uploadedCount + _pendingPhotos.length;
        final int maxCount = DailyCarePhotoService.maxPhotosPerSession;
        final int remaining = currentCount >= maxCount
            ? 0
            : maxCount - currentCount;
        final bool reachedLimit = remaining <= 0;
        final int pendingCount = _pendingPhotos.length;

        final String quotaText = pendingCount > 0
            ? '本場照片 $currentCount / $maxCount 張（已上傳 $uploadedCount、待儲存 $pendingCount）'
            : remaining > 0
            ? '本場已上傳 $uploadedCount / $maxCount 張，尚可上傳 $remaining 張'
            : '本場已上傳 $uploadedCount / $maxCount 張，照片額度已用完';

        return _illustratedSection(
          cardKey: DailyCareJournalCardKeys.photos,
          title: '照護照片',
          trailing: null,
          children: <Widget>[
            Text(
              quotaText,
              style: TextStyle(
                fontSize: 12,
                color: reachedLimit ? Colors.red : Colors.grey.shade700,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '每場最多 3 張，以已成功上傳的照片為準。文字可重複儲存，不會清掉或重複上傳既有照片。',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),

            if (photos.isNotEmpty) ...<Widget>[
              const SizedBox(height: 14),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final DailyCarePhotoModel photo = photos[index];
                  final String url = photo.previewUrl.trim();
                  final bool ended = photo.retentionEnded;

                  return Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            color: Colors.grey.shade100,
                            child: ended
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(6),
                                      child: Text(
                                        '照片已到期清除',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  )
                                : url.isEmpty
                                ? const Center(
                                    child: Icon(
                                      Icons.photo_outlined,
                                      color: Colors.grey,
                                    ),
                                  )
                                : Image.network(
                                    url,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: _locked || ended
                            ? const SizedBox.shrink()
                            : Material(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    _confirmDeletePhoto(photo);
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(5),
                                    child: Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ],
            if (_pendingPhotos.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List<Widget>.generate(_pendingPhotos.length, (
                  int index,
                ) {
                  return Stack(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _pendingPhotos[index],
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _pendingPhotos.removeAt(index);
                              _uploadedPendingCount = 0;
                            });
                          },
                          child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],

            if (!_locked && !reachedLimit) ...<Widget>[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _uploadingPhoto
                      ? null
                      : () => _pickPendingPhoto(photos),
                  icon: _uploadingPhoto
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(_uploadingPhoto ? '上傳中...' : '本機選擇照片'),
                ),
              ),
            ],
            if (!_locked &&
                (photos.isNotEmpty || _pendingPhotos.isNotEmpty)) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('arrange-care-photos'),
                onPressed: _saving || _uploadingPhoto
                    ? null
                    : () => _arrangePhotos(photos),
                icon: const Icon(Icons.photo_size_select_large_outlined),
                label: const Text('照片編排・張數／位置／取景'),
              ),
            ],
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 620) {
                  return _liveCustomerPreview(photos);
                }
                return OutlinedButton.icon(
                  key: const ValueKey('open-mobile-care-preview'),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('預覽客戶畫面'),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('預覽客戶畫面')),
                          body: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _liveCustomerPreview(
                              photos,
                              fullScreen: true,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _liveCustomerPreview(
    List<DailyCarePhotoModel> uploaded, {
    bool fullScreen = false,
  }) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _temperatureController,
        _humidityController,
        _generalNoteController,
        ..._customTextControllers.values,
      ]),
      builder: (context, _) {
        final values = <String, dynamic>{
          ..._values,
          'temperature': _temperatureController.text.trim(),
          'humidity': _humidityController.text.trim(),
          if (_enabled('generalNote'))
            'generalNote': _generalNoteController.text.trim(),
          for (final entry in _customTextControllers.entries)
            entry.key: entry.value.text.trim(),
        };
        values[DailyCarePhotoComposition.key] =
            DailyCarePhotoComposition.decode(
              values[DailyCarePhotoComposition.key],
            ).remap(_uploadedPhotoIds).encode();
        final photos = _compositionPhotos(uploaded);
        final previewSetting = DailyCareJournalSnapshot.resolve(
          _setting,
          _loadedRecord,
        );
        final record = DailyCareRecordModel(
          id: _dailyCareRecordId,
          shopId: widget.shopId,
          bookingId: widget.bookingId,
          roomId: widget.roomId,
          roomName: widget.roomName,
          recordDate: widget.recordDate,
          sessionIndex: widget.sessionIndex,
          sessionName: widget.sessionName,
          values: values,
          petNotes: _loadedRecord?.petNotes ?? {},
          petReports: _loadedRecord?.petReports ?? {},
          photoCount: photos.length,
          createdAt: _loadedRecord?.createdAt,
          updatedAt: _loadedRecord?.updatedAt,
          serviceType: widget.serviceType,
        );
        final dateKey = DailyCareDateHelper.dateKey(widget.recordDate);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '顧客端即時預覽',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              '選入照片即可預覽，尚未送出。相框只用於顯示；查看與下載照片不含相框。',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            if (fullScreen)
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DailyCareJournalPageBackground(
                          setting: previewSetting,
                        ),
                      ),
                      DailyCareJournalRenderer(
                        setting: previewSetting.copyWith(
                          enabledFields: widget.enabledFields,
                          customFields: widget.customFields,
                        ),
                        stay: _previewStay,
                        dateKeys: [dateKey],
                        selectedDateKey: dateKey,
                        sessionTabs: [
                          DailyCareJournalSessionTab(
                            sessionIndex: widget.sessionIndex,
                            sessionName: widget.sessionName,
                          ),
                        ],
                        selectedSessionIndex: widget.sessionIndex,
                        record: record,
                        fallbackRoomName: widget.roomName,
                        photos: photos,
                        photosBoundToSelectedRecord: true,
                        showPhotoSection: widget.photoEnabled,
                        shopName: _previewShopName,
                        isDaycare:
                            widget.serviceType == DailyCareServiceTypes.daycare,
                      ),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: 640,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DailyCareJournalPageBackground(
                          setting: previewSetting,
                        ),
                      ),
                      DailyCareJournalRenderer(
                        setting: previewSetting.copyWith(
                          enabledFields: widget.enabledFields,
                          customFields: widget.customFields,
                        ),
                        stay: _previewStay,
                        dateKeys: [dateKey],
                        selectedDateKey: dateKey,
                        sessionTabs: [
                          DailyCareJournalSessionTab(
                            sessionIndex: widget.sessionIndex,
                            sessionName: widget.sessionName,
                          ),
                        ],
                        selectedSessionIndex: widget.sessionIndex,
                        record: record,
                        fallbackRoomName: widget.roomName,
                        photos: photos,
                        photosBoundToSelectedRecord: true,
                        showPhotoSection: widget.photoEnabled,
                        shopName: _previewShopName,
                        isDaycare:
                            widget.serviceType == DailyCareServiceTypes.daycare,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  DailyCareCustomField? _findCustomField(String id) {
    for (final DailyCareCustomField field in widget.customFields) {
      if (field.id == id) {
        return field;
      }
    }

    return null;
  }

  List<DailyCareCustomField> _customFieldsByCategory(String category) {
    return widget.customFields
        .where((DailyCareCustomField field) => field.category == category)
        .toList();
  }

  Widget _customFieldWidget(DailyCareCustomField field) {
    switch (field.inputType) {
      case 'amount':
        return _choiceRow(
          keyName: field.id,
          label: field.label,
          options: const <String>['無', '少', '一般', '多'],
        );

      case 'condition':
        return _choiceRow(
          keyName: field.id,
          label: field.label,
          options: const <String>['正常', '偏少', '偏多', '異常'],
        );

      case 'text':
        final TextEditingController controller = _customTextControllers
            .putIfAbsent(field.id, () => TextEditingController());

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextField(
            key: PageStorageKey('report-field-${field.id}'),
            controller: controller,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: field.label,
              hintText: '請填寫${field.label}',
              border: const OutlineInputBorder(),
            ),
          ),
        );

      case 'yesNo':
      default:
        return _choiceRow(
          keyName: field.id,
          label: field.label,
          options: const <String>['無', '有'],
        );
    }
  }

  static const List<String> _fixedConditionOptions = <String>[
    '正常',
    '偏少',
    '偏多',
    '異常',
  ];

  Widget _choiceRow({
    required String keyName,
    required List<String> options,
    String? label,
  }) {
    final String? selected = _values[keyName];

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label ?? _labels[keyName] ?? keyName,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((String value) {
              final tone = DailyCareConditionTone.colorFor(value);
              return ChoiceChip(
                label: DailyCareConditionText(
                  value,
                  semanticColor: selected == value,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                selectedColor: DailyCareConditionTone.fillFor(value),
                checkmarkColor: tone,
                selected: selected == value,
                onSelected: _locked
                    ? null
                    : (_) {
                        setState(() {
                          _values[keyName] = value;
                        });
                      },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  bool _enabled(String key) {
    if (DailyCareReportFormat.isAlwaysOn(key)) {
      return true;
    }
    return widget.enabledFields.contains(key);
  }

  bool _hasAny(List<String> keys) {
    return keys.any(_enabled);
  }
}
