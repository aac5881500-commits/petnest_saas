import '../services/booking_settlement_math.dart';
import '../utils/safe_parse.dart';

class BookingChargeLine {
  const BookingChargeLine(this.label, this.amount, [this.detail = '']);
  final String label, detail;
  final int? amount;
}

/// Presentation of saved order snapshots. Never writes or changes pricing.
class BookingChargeBreakdown {
  BookingChargeBreakdown(this.booking, {int? totalOverride}) {
    lodgingKnown =
        booking['roomSubtotal'] != null || money(booking['basePrice']) > 0;
    final pets = SafeParse.parseMapList(booking['pets']);
    final nights = money(booking['nights']);
    final extraCats = money(
      booking['extraPetTotal'] ??
          money(booking['extraPetPrice']) *
              money(booking['extraPetCount']) *
              nights,
    );
    final special = money(booking['specialDateSurchargeAmount']);
    lodging = money(
      booking['roomSubtotal'] ??
          money(booking['basePrice']) * nights + extraCats + special,
    );
    final basic = lodging - extraCats - special;
    lodgingLines = [
      BookingChargeLine(
        '房費',
        basic,
        money(booking['basePrice']) > 0 &&
                money(booking['basePrice']) * nights == basic
            ? 'NT\$ ${money(booking['basePrice'])} × $nights 晚'
            : '$nights 晚',
      ),
      if (extraCats != 0)
        BookingChargeLine(
          '多貓加價',
          extraCats,
          money(booking['extraPetPrice']) > 0 &&
                  money(booking['extraPetPrice']) *
                          money(booking['extraPetCount']) *
                          nights ==
                      extraCats
              ? 'NT\$ ${money(booking['extraPetPrice'])} × ${money(booking['extraPetCount'])} 隻 × $nights 晚'
              : '${money(booking['extraPetCount'])} 隻加收 × $nights 晚',
        ),
      if (special != 0) BookingChargeLine('特殊日期加價', special),
    ];
    final ids = SafeParse.parseList(booking['petIds']);
    final catCount = pets.isNotEmpty ? pets.length : ids.length;
    lodgingCaption = '$nights 晚${catCount > 0 ? '・$catCount 隻貓' : ''}';
    final petNames = {
      for (final pet in pets)
        '${pet['petId'] ?? pet['id']}': '${pet['name'] ?? ''}',
    };
    serviceLines = [];
    for (final addon in SafeParse.parseMapList(booking['addons'])) {
      if (isMedication(addon)) continue;
      final count = money(addon['count'] ?? addon['quantity'] ?? 1);
      final price = money(addon['price']);
      final amount = money(addon['total'] ?? addon['amount'] ?? price * count);
      final names = <String>{
        ...SafeParse.parseList(addon['petNames']).map((v) => '$v'),
        ...SafeParse.parseList(
          addon['selectedPetIds'] ?? addon['petIds'],
        ).map((id) => petNames['$id'] ?? ''),
        ...SafeParse.parseMapList(
          addon['selections'],
        ).map((v) => '${v['petName'] ?? petNames['${v['petId']}'] ?? ''}'),
      }..remove('');
      final schedules = <String>[];
      for (final selection in SafeParse.parseMapList(addon['selections'])) {
        final name =
            '${selection['petName'] ?? petNames['${selection['petId']}'] ?? ''}';
        for (final day in SafeParse.parseMapList(selection['dates'])) {
          final labels = SafeParse.parseList(
            day['slotLabels'],
          ).map((v) => '$v').where((v) => v.isNotEmpty).toList();
          if (labels.isNotEmpty) {
            schedules.add('$name・${day['date'] ?? ''} ${labels.join('、')}');
          }
        }
      }
      if (schedules.isEmpty) {
        final slots = SafeParse.parseMapList(
          addon['selectedTimeSlots'],
        ).map((v) => '${v['label'] ?? ''}').where((v) => v.isNotEmpty).toList();
        if (slots.isNotEmpty) schedules.add('時段：${slots.join('、')}');
      }
      serviceLines.add(
        BookingChargeLine(
          '${addon['name'] ?? addon['label'] ?? '加值服務'}',
          amount,
          [
            if (price > 0 && price * count == amount) '單價 NT\$ $price × $count',
            if (names.isNotEmpty) '寵物：${names.join('、')}',
            ...schedules,
          ].join('\n'),
        ),
      );
    }
    final extras = SafeParse.parseMapList(booking['extraCharges']);
    for (final extra in extras.where((entry) => !isMedication(entry))) {
      serviceLines.add(
        BookingChargeLine(
          '${extra['title'] ?? extra['name'] ?? '追加服務'}',
          money(extra['amount']),
          '${extra['note'] ?? ''}',
        ),
      );
    }
    if (extras.isEmpty && BookingSettlementMath.extraChargeSum(booking) != 0) {
      serviceLines.add(
        BookingChargeLine(
          '其他追加費用',
          BookingSettlementMath.extraChargeSum(booking),
        ),
      );
    }
    final overtime = money(booking['overtimeAmount']);
    if (overtime != 0) serviceLines.add(BookingChargeLine('超時費用', overtime));
    services = serviceLines.fold(0, (sum, line) => sum + (line.amount ?? 0));
    final med = SafeParse.parseMap(booking['medication']);
    final medSetting = SafeParse.parseMap(med['setting']);
    final advance = BookingSettlementMath.advanceMedicationAmount(booking);
    final inactive = ['cancelled', 'declined'].contains(med['state']);
    final finalized = med['finalized'] == true;
    final finalExtras = extras.where(isMedication).toList();
    medication = inactive
        ? 0
        : finalExtras.isNotEmpty
        ? finalExtras.fold(0, (sum, line) => sum + money(line['amount']))
        : finalized
        ? money(med['finalAmount'])
        : advance > 0
        ? advance
        : BookingSettlementMath.pendingMedicationEstimate(booking);
    medicationCaption = inactive
        ? '未成立／已取消'
        : finalized
        ? '最終費用・${advance > 0 || medSetting['paymentTiming'] == 'advance' ? '預約先收' : '退房收費'}'
        : (advance > 0 || medSetting['paymentTiming'] == 'advance'
              ? '預約先收預估費用'
              : '預估費用・退房核對');
    medicationLines = [];
    final units = money(SafeParse.parseMap(med['finalQuote'])['units']);
    final price = money(medSetting['price']);
    if (finalized && units > 0) {
      medicationLines.add(
        BookingChargeLine(
          '最終計費',
          medication,
          price > 0 && units * price == medication
              ? '$units 個計費單位 × NT\$ $price'
              : '$units 個計費單位，依本訂單規則結算',
        ),
      );
    }
    final types = {
      'oral': '口服藥',
      'eye': '點眼藥',
      'ear': '點耳藥',
      'topical': '擦藥',
      'spray': '噴藥',
      'supplement': '保健品',
    };
    for (final medicine in SafeParse.parseMapList(
      SafeParse.parseMap(med['request'])['medicines'],
    )) {
      final name = SafeParse.parseString(medicine['name']);
      medicationLines.add(
        BookingChargeLine(
          '${petNames['${medicine['petId']}'] ?? '寵物'}・${name.isNotEmpty ? name : types['${medicine['type']}'] ?? '用藥'}',
          null,
          [
            types['${medicine['type']}'] ?? '',
            '${medicine['dose'] ?? ''}',
            '${medicine['instruction'] ?? ''}',
          ].where((v) => v.isNotEmpty).join('・'),
        ),
      );
    }
    if (advance > 0) {
      medicationLines.add(BookingChargeLine('原列預估費用（對帳，不再加總）', advance));
    }
    if (finalized && advance > 0) {
      medicationLines.add(
        BookingChargeLine('用藥差額（已反映於應收）', medication - advance),
      );
    }
    medicationNote = advance > 0
        ? '最終費用取代原列費用，只核算差額，不會重複收取。原列金額不代表已實際入帳。'
        : '用藥依本訂單確認規則及執行結果核算；各藥品不另重複計次。';
    discountLines = [
      if (money(booking['discountAmount']) != 0)
        BookingChargeLine(
          SafeParse.parseString(booking['discountCampaignName']).isEmpty
              ? '活動折扣'
              : '${booking['discountCampaignName']}',
          -money(booking['discountAmount']),
        ),
      if (money(booking['couponDiscountAmount']) != 0)
        BookingChargeLine(
          SafeParse.parseString(booking['couponName']).isEmpty
              ? '優惠券折抵'
              : '${booking['couponName']}',
          -money(booking['couponDiscountAmount']),
        ),
      if (money(booking['pointAmount'] ?? booking['pointsDiscountAmount']) != 0)
        BookingChargeLine(
          '點數折抵',
          -money(booking['pointAmount'] ?? booking['pointsDiscountAmount']),
        ),
    ];
    discount = discountLines.fold(0, (sum, line) => sum + (line.amount ?? 0));
    manual = money(booking['manualAdjust']);
    subtotal = lodging + services + medication;
    total = totalOverride ?? BookingSettlementMath.expectedTotal(data: booking);
    unexplainedDifference = total - (subtotal + discount + manual);
  }
  final Map<String, dynamic> booking;
  static int money(Object? value) => SafeParse.parseMoney(value);
  static bool isMedication(Map<String, dynamic> item) =>
      item['id'] == 'medication' || item['type'] == 'medication';
  late final bool lodgingKnown;
  late final int lodging,
      services,
      medication,
      subtotal,
      discount,
      manual,
      total,
      unexplainedDifference;
  late final String lodgingCaption, medicationCaption, medicationNote;
  late final List<BookingChargeLine> lodgingLines,
      serviceLines,
      medicationLines,
      discountLines;
}
