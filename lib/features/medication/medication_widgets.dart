import '../../core/models/medication_discount_notice.dart';
import 'medication_record_card.dart';
import 'medication_arrangement_tabs.dart';
import '../../core/models/customer_schedule_cutoff.dart';
import 'care_task_photo_field.dart';
import 'care_opening_notice.dart';
import 'dart:async';
import 'dart:typed_data';
import 'booking_time_test_banner.dart';
import 'medication_fee_summary.dart';
import 'medication_execution_overview.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'care_actual_time_field.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/booking_medication_task.dart';
import 'package:petnest_saas/core/models/booking_kind.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:image/image.dart' as imaging;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/utils/safe_parse.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_ui.dart';

// Feature sections share this library to preserve private helpers and public imports.
part 'medication_settings_page.dart';
part 'medication_request_editor.dart';
part 'medication_medicine_dialog.dart';
part 'booking_medication_request_section.dart';
part 'medication_request_summary.dart';
part 'booking_medication_panel.dart';
part 'medication_execution_form.dart';
part 'medication_arrangement_flow.dart';

bool isCancelledMedicationBooking(Map<String, dynamic> booking) => const {
  'cancelled',
  'no_show',
  'rejected',
  'expired',
  'refused',
}.contains('${booking['status'] ?? ''}');

String? bookingMedicationListSummary(Map<String, dynamic> booking) {
  if (isCancelledMedicationBooking(booking)) return null;
  final medication = medMap(booking['medication']);
  if (medication.isEmpty) return null;
  return '用藥協助・${medication['finalized'] == true ? '已結算' : medicationStates[medication['state']] ?? '待確認'}${showMedicationDiscountNotice(booking) ? '\n$medicationDiscountListNotice' : ''}';
}

const medicationTypes = <String, String>{
  'oral': '口服藥',
  'eye': '點眼藥',
  'ear': '點耳藥',
  'topical': '擦藥',
  'spray': '噴藥',
  'supplement': '保健品',
};
const medicationModes = <String, String>{
  'free': '免費',
  'visit': '按次收費',
  'day': '按日收費',
  'quote': '評估後報價',
};
const medicationStates = <String, String>{
  'pending_shop': '待店家確認',
  'pending_customer': '待客人確認',
  'confirmed': '雙方已確認',
  'declined': '店家無法提供',
  'cancelled': '已取消協助',
};
const medicationResults = <String, String>{
  'pending': '待執行',
  'done': '已完成',
  'partial': '部分完成，待確認',
  'failed': '未成功',
  'skipped': '未執行',
  'mixed': '已拌食，待確認食用',
};
Map<String, dynamic> medMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> medList(Object? value) => value is List
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];
String medPetId(Map<String, dynamic> p) => '${p['petId'] ?? p['id'] ?? ''}';
String medDate(Object? v) {
  final d = v is Timestamp ? v.toDate() : DateTime.tryParse('$v');
  return d == null
      ? '待確認'
      : DateFormat(
          'MM/dd HH:mm',
        ).format(d.toUtc().add(const Duration(hours: 8)));
}

String medIso(DateTime d) =>
    '${DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(d)}+08:00';
String _medPriceUnit(Object? mode) => switch (mode) {
  'visit' => '次',
  'day' => '日',
  'night' => '晚',
  _ => '',
};

String _medCountRule(Map<String, dynamic> setting) {
  final split = setting['splitTypes'] == true;
  return switch (setting['mode']) {
    'visit' =>
      split
          ? '每隻貓依照護期間安排的時間計次，同一時間的不同用藥類型各算一次。'
          : '每隻貓依照護期間安排的時間計次，同一時間有多項用藥也只算一次。',
    'day' => [
      switch (setting['dayRule']) {
        'stay_days' => '只算有計費服務的住宿日，退房日的用藥併入最後一個住宿日。',
        'all_dates' => '按交接期間的日曆日計費，首尾日都算。',
        _ => '按有計費服務的日曆日計費。',
      },
      split ? '同一隻貓每天按用藥類型分開收費，同類型多次不加價。' : '同一隻貓一天餵多次也只收一天。',
    ].join(),
    'night' => '依交接期間的跨夜數計費，同日最低一晚。${split ? '不同用藥類型分開收費。' : ''}',
    _ => '',
  };
}

String medRule(Map<String, dynamic> setting, {bool includeFeeWaivers = true}) {
  final mode = setting['mode'];
  if (mode == 'free') return '免費，服務安排仍須雙方確認。';
  final times = setting['includedTimes'] as num? ?? 0;
  final pills = setting['includedPills'] as num? ?? 0;
  final unit = _medPriceUnit(mode);
  return [
    if (unit.isEmpty)
      '評估後報價，雙方確認後生效。'
    else ...[
      "${mode == 'night' ? '按晚收費（既有規則）' : medicationModes[mode]}：每隻貓每$unit ${setting['price'] ?? 0} 元。",
      _medCountRule(setting),
    ],
    if (includeFeeWaivers && setting['mixFree'] == true) '可拌食者免費。',
    if (includeFeeWaivers && setting['successOnly'] == true) '未成功的服務不計費。',
    medicationDiscountRule,
    if (times > 0) '每日含 $times 次，超過另報價。',
    if (pills > 0) '每次含 $pills 顆，超過另報價。',
  ].join(' ');
}

class _MedicationWaiverNotices extends StatelessWidget {
  const _MedicationWaiverNotices(this.setting);

  final Map<String, dynamic> setting;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (setting['mixFree'] == true)
          ListTile(
            tileColor: colors.primaryContainer,
            textColor: colors.onPrimaryContainer,
            leading: Icon(
              Icons.restaurant_outlined,
              color: colors.onPrimaryContainer,
            ),
            title: const Text(
              '可拌食者免費',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('依原用藥指示可拌入食物時，該項用藥協助免費。'),
          ),
        if (setting['mixFree'] == true && setting['successOnly'] == true)
          const SizedBox(height: 8),
        if (setting['successOnly'] == true)
          ListTile(
            tileColor: colors.tertiaryContainer,
            textColor: colors.onTertiaryContainer,
            leading: Icon(
              Icons.receipt_long_outlined,
              color: colors.onTertiaryContainer,
            ),
            title: const Text(
              '未成功不計費',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('請記錄每次執行結果，退房時會依結果核算用藥費。'),
          ),
      ],
    );
  }
}

Future<Map<String, dynamic>> medCall(
  String name,
  Map<String, dynamic> data,
) async {
  final result = await FirebaseFunctions.instanceFor(
    region: 'asia-east1',
  ).httpsCallable(name).call(data);
  return medMap(result.data);
}

String medicationErrorMessage(Object error) {
  if (error is FirebaseFunctionsException) {
    if (['internal', 'unavailable', 'not-found'].contains(error.code)) {
      return '用藥服務暫時無法使用，這次操作未完成，請稍後再試。';
    }
    if (error.code == 'unauthenticated') return '登入已逾時，請重新登入後再儲存。';
    if (error.code == 'permission-denied') return '目前帳號沒有操作用藥協助的權限，請由店主確認權限。';
    if (error.code == 'deadline-exceeded') return '連線逾時，請重新讀取設定確認是否已儲存，再重試。';
    return error.message ?? '操作未完成，請稍後再試。';
  }
  return '$error';
}

void medError(BuildContext context, Object e) {
  final text = medicationErrorMessage(e);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<DateTime?> medPickDateTime(
  BuildContext context,
  DateTime initial,
  DateTime first,
  DateTime last,
) async {
  final day = await showDatePicker(
    context: context,
    initialDate: initial.isBefore(first)
        ? first
        : initial.isAfter(last)
        ? last
        : initial,
    firstDate: DateUtils.dateOnly(first),
    lastDate: DateUtils.dateOnly(last),
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  return time == null
      ? null
      : DateTime(day.year, day.month, day.day, time.hour, time.minute);
}

Widget medCard(String title, List<Widget> children) => Card(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  ),
);
Widget medInput(
  TextEditingController c,
  String label, {
  bool required = false,
  bool number = false,
  int lines = 1,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 6),
  child: TextFormField(
    controller: c,
    maxLines: lines,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (v) => required && (v ?? '').trim().isEmpty ? '請填寫$label' : null,
  ),
);

Future<void> showMedicationPhoto(BuildContext context, String path) async {
  try {
    final bytes = await FirebaseStorage.instance
        .ref(path)
        .getData(5 * 1024 * 1024);
    if (context.mounted && bytes != null) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('藥袋／用藥說明'),
          content: SizedBox(
            width: 600,
            child: InteractiveViewer(child: Image.memory(bytes)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('關閉'),
            ),
          ],
        ),
      );
    }
  } catch (e) {
    if (context.mounted) medError(context, e);
  }
}

bool medicationCollectsAdvance(Map<String, dynamic> setting) =>
    setting['enabled'] == true &&
    ['visit', 'day', 'night'].contains(setting['mode']) &&
    setting['paymentTiming'] == 'advance';

String medicationPaymentDescription(Map<String, dynamic> setting) =>
    medicationCollectsAdvance(setting)
    ? '預估用藥費隨預約收取；退房依實際結果重新結算。差額先抵扣尾款，已多付的部分由店家辦理退費。'
    : '預約時先顯示用藥預估費；退房依實際結果計入應付金額。';

List<Map<String, dynamic>> _datedMedicationTimes(Map<String, dynamic> entry) =>
    medList(entry['dates']);

List<String> _medTimes(Map<String, dynamic> entry) =>
    SafeParse.parseList(entry['times']).whereType<String>().toSet().toList();

String medicationBookingRate(Map<String, dynamic> setting) {
  final price = setting['price'] ?? 0;
  return switch (setting['mode']) {
    'visit' => 'NT\$ $price／每貓每次',
    'day' || 'night' => 'NT\$ $price／每貓每日',
    'free' => '免費',
    _ => '店家確認後報價',
  };
}

int? medicationPreferenceAmount(
  Map<String, dynamic> setting,
  List<Map<String, dynamic>> preferences,
  int stayDays,
) => _medicationPreferenceQuote(setting, preferences, stayDays)?.amount;

({int units, int amount})? _medicationPreferenceQuote(
  Map<String, dynamic> setting,
  List<Map<String, dynamic>> preferences,
  int stayDays,
) {
  if (setting['enabled'] != true || stayDays <= 0) return null;
  final mode = setting['mode'];
  if (!['visit', 'day', 'night', 'free'].contains(mode)) return null;
  final limit = SafeParse.parseMoney(setting['includedTimes']);
  final allowedTypes = SafeParse.parseList(setting['types']);
  final datedVisits = <(String, String, String), Set<String>>{};
  var legacyUnits = 0;
  for (final entry in preferences) {
    final petId = entry['petId'];
    final types = SafeParse.parseList(
      entry['types'],
    ).whereType<String>().toSet();
    if (petId is! String ||
        types.isEmpty ||
        !types.every(allowedTypes.contains)) {
      return null;
    }
    final groups = setting['splitTypes'] == true ? types : const {'all'};
    if (!entry.containsKey('dates')) {
      final times = _medTimes(entry);
      if (times.isEmpty ||
          (mode != 'free' && limit > 0 && times.length > limit)) {
        return null;
      }
      legacyUnits +=
          stayDays * groups.length * (mode == 'visit' ? times.length : 1);
      continue;
    }
    final dates = _datedMedicationTimes(entry);
    if (dates.isEmpty || types.length != 1) return null;
    for (final day in dates) {
      final date = day['date'];
      final times = _medTimes(day);
      if (date is! String || times.isEmpty) return null;
      datedVisits
          .putIfAbsent((petId, date, groups.single), () => {})
          .addAll(times);
    }
  }
  if (mode != 'free' &&
      limit > 0 &&
      datedVisits.values.any((times) => times.length > limit)) {
    return null;
  }
  final units =
      legacyUnits +
      (mode == 'visit'
          ? datedVisits.values.fold<int>(
              0,
              (runningUnits, times) => runningUnits + times.length,
            )
          : datedVisits.length);
  if (units == 0) return null;
  final unitPrice = mode == 'free'
      ? 0
      : (setting['price'] as num?)?.toInt() ?? 0;
  return (units: units, amount: units * unitPrice);
}

int _bookingMedicationStayDays(Map<String, dynamic> booking) {
  final start = SafeParse.parseDate(booking['startDate']);
  final end = SafeParse.parseDate(booking['endDate']);
  if (start == null || end == null) return 0;
  DateTime taiwanDay(DateTime date) {
    final taiwan = date.toUtc().add(const Duration(hours: 8));
    return DateTime.utc(taiwan.year, taiwan.month, taiwan.day);
  }

  return taiwanDay(end).difference(taiwanDay(start)).inDays;
}
