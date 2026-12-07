// 檔案名稱：lib/core/widgets/booking_payment_proof_button.dart
// 功能說明：住宿／安親共用：查看付款回傳照片（相容舊欄位，失敗顯示空狀態）

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/debug/chat_error_probe.dart';
import 'package:petnest_saas/core/services/booking_payment_status.dart';
import 'package:petnest_saas/core/services/booking_settlement_math.dart';
import 'package:petnest_saas/core/services/shop_payment_methods.dart';
import 'package:petnest_saas/core/utils/safe_parse.dart';

class BookingPaymentProofRecord {
  const BookingPaymentProofRecord({
    required this.proofId,
    required this.imageUrl,
    required this.purpose,
    this.storagePath = '',
    this.amount = 0,
    this.last5 = '',
    this.submittedAt,
    this.confirmedAt,
    this.confirmedBy = '',
    this.legacy = false,
    this.reviewStatus = '',
    this.reviewReason = '',
  });

  final String proofId;
  final String imageUrl;
  final String storagePath;
  final String purpose;
  final int amount;
  final String last5;
  final DateTime? submittedAt;
  final DateTime? confirmedAt;
  final String confirmedBy;
  final bool legacy;
  final String reviewStatus, reviewReason;

  String get purposeLabel {
    switch (purpose) {
      case 'balance':
      case 'top_up':
      case 'additional':
        return '結算尾款';
      case 'full':
        return '全額付款';
      default:
        return '訂金';
    }
  }

  bool get confirmed => confirmedAt != null;
}

class BookingPaymentProof {
  BookingPaymentProof._();

  static const List<String> urlKeys = <String>[
    'transferImageUrl',
    'transferScreenshotUrl',
    'transferProofUrl',
    'paymentProofUrl',
    'paymentImageUrl',
    'depositImageUrl',
    'depositProofUrl',
  ];

  static const List<String> listKeys = <String>[
    'transferImageUrls',
    'paymentProofUrls',
  ];

  static List<String> urls(Map<String, dynamic> data) {
    return records(
      data,
    ).map((BookingPaymentProofRecord e) => e.imageUrl).toList();
  }

  /// Only pending proof needs the prominent shortcut; history stays in finance.
  static bool hasPendingReview(Map<String, dynamic> data) =>
      records(data).any((record) {
        if (record.confirmed ||
            ['superseded', 'needs_correction'].contains(record.reviewStatus)) {
          return false;
        }
        if (normalizePurpose(record.purpose) == 'balance') {
          return BookingSettlementMath.remainingDue(data: data) > 0;
        }
        return data['depositStatus'] != 'needs_correction' &&
            !BookingPaymentStatus.initialPaymentChoice(data).settled;
      });

  static String normalizePurpose(String purpose) {
    switch (purpose.trim()) {
      case 'balance':
      case 'top_up':
      case 'additional':
        return 'balance';
      case 'full':
        return 'full';
      default:
        return 'deposit';
    }
  }

  static List<BookingPaymentProofRecord> records(Map<String, dynamic> data) {
    final List<BookingPaymentProofRecord> out = <BookingPaymentProofRecord>[];
    final Set<String> seenProofIds = <String>{};
    final Set<String> proofUrls = <String>{};
    final Set<String> seenLegacyUrls = <String>{};

    void addProof(BookingPaymentProofRecord record) {
      if (record.imageUrl.isEmpty) {
        return;
      }
      if (record.proofId.isNotEmpty && seenProofIds.contains(record.proofId)) {
        return;
      }
      if (record.proofId.isNotEmpty) {
        seenProofIds.add(record.proofId);
      }
      proofUrls.add(record.imageUrl);
      out.add(record);
    }

    void addLegacy(BookingPaymentProofRecord record) {
      if (record.imageUrl.isEmpty) {
        return;
      }
      if (proofUrls.contains(record.imageUrl) ||
          seenLegacyUrls.contains(record.imageUrl)) {
        return;
      }
      seenLegacyUrls.add(record.imageUrl);
      out.add(record);
    }

    final Object? rawList = data['paymentProofs'];
    if (rawList is List) {
      for (final Object? item in rawList) {
        if (item is! Map) {
          continue;
        }
        final Map<String, dynamic> map = Map<String, dynamic>.from(item);
        addProof(
          BookingPaymentProofRecord(
            proofId: SafeParse.parseString(map['proofId']),
            imageUrl: SafeParse.parseString(map['imageUrl']),
            storagePath: SafeParse.parseString(map['storagePath']),
            purpose: SafeParse.parseString(map['purpose']).isEmpty
                ? 'deposit'
                : SafeParse.parseString(map['purpose']),
            amount: SafeParse.parseMoney(map['amount']),
            last5: SafeParse.parseString(map['last5'] ?? map['transferLast5']),
            submittedAt: SafeParse.parseDate(map['submittedAt']),
            confirmedAt: SafeParse.parseDate(map['confirmedAt']),
            confirmedBy: SafeParse.parseString(map['confirmedBy']),
            reviewStatus: SafeParse.parseString(map['reviewStatus']),
            reviewReason: SafeParse.parseString(map['reviewReason']),
          ),
        );
      }
    }

    final bool depositConfirmed = BookingPaymentStatus.isDepositConfirmed(data);
    final DateTime? depositPaidAt = SafeParse.parseDate(
      data['depositPaidAt'] ?? data['depositConfirmedAt'],
    );
    for (final String key in urlKeys) {
      final String url = SafeParse.parseString(data[key]);
      addLegacy(
        BookingPaymentProofRecord(
          proofId: 'legacy_$key',
          imageUrl: url,
          storagePath: SafeParse.parseString(data['transferImagePath']),
          purpose: 'deposit',
          amount: BookingPaymentStatus.resolveDepositAmount(data),
          last5: SafeParse.parseString(data['transferLast5']),
          submittedAt: SafeParse.parseDate(data['depositSubmittedAt']),
          confirmedAt: depositConfirmed ? depositPaidAt : null,
          confirmedBy: SafeParse.parseString(data['depositConfirmedBy']),
          legacy: true,
        ),
      );
    }
    for (final String key in listKeys) {
      final dynamic raw = data[key];
      if (raw is List) {
        for (int i = 0; i < raw.length; i++) {
          addLegacy(
            BookingPaymentProofRecord(
              proofId: 'legacy_${key}_$i',
              imageUrl: raw[i]?.toString() ?? '',
              purpose: 'deposit',
              last5: SafeParse.parseString(data['transferLast5']),
              legacy: true,
            ),
          );
        }
      }
    }
    final String topUpUrl = SafeParse.parseString(
      data['settlementTopUpTransferImageUrl'],
    );
    addLegacy(
      BookingPaymentProofRecord(
        proofId: 'legacy_settlement_top_up',
        imageUrl: topUpUrl,
        storagePath: SafeParse.parseString(
          data['settlementTopUpTransferImagePath'],
        ),
        purpose: BookingSettlementMath.isSettlementConfirmed(data)
            ? 'balance'
            : 'balance',
        amount: BookingSettlementMath.remainingDue(data: data),
        last5: SafeParse.parseString(data['settlementTopUpTransferLast5']),
        submittedAt: SafeParse.parseDate(data['settlementTopUpSubmittedAt']),
        confirmedAt: SafeParse.parseDate(data['settlementTopUpCollectedAt']),
        legacy: true,
      ),
    );
    return out;
  }

  static List<String> uniqueLast5(Map<String, dynamic> data) {
    final Set<String> seen = <String>{};
    final List<String> out = <String>[];
    for (final BookingPaymentProofRecord record in records(data)) {
      final String code = record.last5.trim();
      if (code.isEmpty || seen.contains(code)) {
        continue;
      }
      seen.add(code);
      out.add(code);
    }
    return out;
  }

  static String last5Summary(Map<String, dynamic> data) {
    return uniqueLast5(data).join('、');
  }

  static bool hasImageForPurpose(Map<String, dynamic> data, String purpose) {
    final String want = normalizePurpose(purpose);
    return records(data).any(
      (BookingPaymentProofRecord e) =>
          normalizePurpose(e.purpose) == want && e.imageUrl.isNotEmpty,
    );
  }

  static BookingPaymentProofRecord? latestUnconfirmedBalance(
    Map<String, dynamic> data,
  ) {
    final List<BookingPaymentProofRecord> items = records(data)
        .where(
          (BookingPaymentProofRecord e) =>
              normalizePurpose(e.purpose) == 'balance' &&
              e.imageUrl.isNotEmpty &&
              e.confirmedAt == null,
        )
        .toList();
    if (items.isEmpty) {
      return null;
    }
    DateTime? latestAt;
    BookingPaymentProofRecord latest = items.last;
    for (final BookingPaymentProofRecord item in items) {
      final DateTime? at = item.submittedAt;
      if (at == null) {
        latest = item;
        continue;
      }
      if (latestAt == null || !at.isBefore(latestAt)) {
        latestAt = at;
        latest = item;
      }
    }
    return latest;
  }

  static bool shouldShow(Map<String, dynamic> data) {
    return ShopPaymentMethods.isManualBankTransferPayment(
          data['paymentMethod'],
        ) ||
        ShopPaymentMethods.isManualBankTransferPayment(
          data['settlementTopUpMethod'],
        );
  }

  static bool canConfirmManualDeposit(Map<String, dynamic> data) {
    if (!shouldShow(data)) {
      return false;
    }
    final InitialPaymentChoice choice =
        BookingPaymentStatus.initialPaymentChoice(data);
    if (choice.settled || choice.amount <= 0) {
      return false;
    }
    return records(data).any((BookingPaymentProofRecord e) {
      if (e.imageUrl.isEmpty) {
        return false;
      }
      final String purpose = normalizePurpose(e.purpose);
      if (choice.isFull) {
        return purpose == 'full' || purpose == 'deposit';
      }
      return purpose == 'deposit';
    });
  }
}

class BookingPaymentProofButton extends StatelessWidget {
  const BookingPaymentProofButton({
    super.key,
    required this.data,
    this.onConfirmDeposit,
    this.summary = false,
  });

  final bool summary;
  final Map<String, dynamic> data;
  final Future<void> Function()? onConfirmDeposit;

  @override
  Widget build(BuildContext context) {
    final items = BookingPaymentProof.records(data);
    if ((summary && !BookingPaymentProof.hasPendingReview(data)) ||
        (items.isEmpty && (summary || !BookingPaymentProof.shouldShow(data)))) {
      return const SizedBox.shrink();
    }
    return OutlinedButton.icon(
      onPressed: () => _open(context, items),
      icon: const Icon(Icons.photo_outlined, size: 18),
      label: Text(summary ? '付款回傳（${items.length}）' : '查看付款回傳照片'),
    );
  }

  Future<void> _open(
    BuildContext context,
    List<BookingPaymentProofRecord> items,
  ) {
    final bool showConfirm =
        onConfirmDeposit != null &&
        BookingPaymentProof.canConfirmManualDeposit(data);
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return _PaymentProofDialog(
          data: data,
          records: [
            ...items.where((p) => !p.legacy).toList().reversed,
            ...items.where((p) => p.legacy),
          ],
          onConfirmDeposit: showConfirm ? onConfirmDeposit : null,
        );
      },
    );
  }
}

class _PaymentProofDialog extends StatefulWidget {
  const _PaymentProofDialog({
    required this.data,
    required this.records,
    this.onConfirmDeposit,
  });

  final Map<String, dynamic> data;
  final List<BookingPaymentProofRecord> records;
  final Future<void> Function()? onConfirmDeposit;

  @override
  State<_PaymentProofDialog> createState() => _PaymentProofDialogState();
}

class _PaymentProofDialogState extends State<_PaymentProofDialog> {
  bool _busy = false;
  String? _error;
  BookingPaymentProofRecord? _preview;

  Future<void> _confirm() async {
    final Future<void> Function()? action = widget.onConfirmDeposit;
    if (action == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) {
        return;
      }
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _error = ChatErrorProbe.describe(error);
      });
    }
  }

  String _timeLabel(DateTime? time) {
    if (time == null) {
      return '時間未記錄';
    }
    final String m = time.month.toString().padLeft(2, '0');
    final String d = time.day.toString().padLeft(2, '0');
    final String h = time.hour.toString().padLeft(2, '0');
    final String min = time.minute.toString().padLeft(2, '0');
    return '${time.year}-$m-$d $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _preview == null ? '付款回傳照片' : _preview!.purposeLabel,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (_preview != null)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _preview = null;
                            }),
                      child: const Text('返回清單'),
                    ),
                  IconButton(
                    tooltip: '關閉',
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(child: _body()),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (widget.onConfirmDeposit != null && _preview == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: _busy ? null : _confirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      _busy
                          ? '確認中…'
                          : BookingPaymentStatus.initialPaymentChoice(
                              widget.data,
                            ).confirmButtonLabel,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (widget.records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(heightFactor: 1, child: Text('尚無付款回傳照片')),
      );
    }
    if (_preview != null) {
      return InteractiveViewer(
        minScale: 0.8,
        maxScale: 4,
        child: Image.network(
          _preview!.imageUrl,
          height: 560,
          fit: BoxFit.contain,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) {
                return const Center(child: Text('無法載入付款回傳照片'));
              },
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: widget.records.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = widget.records[index];
        final colors = Theme.of(context).colorScheme;
        return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: colors.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: colors.secondaryContainer,
              foregroundColor: colors.onSecondaryContainer,
              child: const Icon(Icons.photo_outlined, size: 20),
            ),
            title: Text(
              '${item.purposeLabel} · NT\$ ${item.amount}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(_timeLabel(item.submittedAt)),
                if (item.last5.isNotEmpty) Text('轉帳後五碼 ${item.last5}'),
                const SizedBox(height: 5),
                Text(
                  item.confirmed
                      ? '已確認'
                      : item.reviewStatus == 'superseded'
                      ? '已重傳・舊版本'
                      : item.reviewStatus == 'needs_correction'
                      ? '店家退回：${item.reviewReason}'
                      : '待店家確認',
                  style: TextStyle(
                    color: item.confirmed ? colors.primary : colors.tertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _preview = item),
          ),
        );
      },
    );
  }
}
