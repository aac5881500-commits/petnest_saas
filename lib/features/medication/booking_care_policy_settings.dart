import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../core/models/booking_care_entry_policy.dart';

typedef LoadCarePolicy =
    Future<({BookingCareEntryPolicy policy, bool canEdit})> Function();
typedef SaveCarePolicy =
    Future<void> Function(Map<String, bool> policy, int revision);

class BookingCarePolicyButton extends StatelessWidget {
  const BookingCarePolicyButton({
    super.key,
    required this.bookingId,
    required this.booking,
    this.loadOverride,
    this.saveOverride,
  });
  final LoadCarePolicy? loadOverride;
  final SaveCarePolicy? saveOverride;
  final String bookingId;
  final Map<String, dynamic> booking;
  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('booking-care-policy-settings'),
    tooltip: '本筆防呆設定',
    icon: const Icon(Icons.tune_rounded, size: 20),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) => _PolicyDialog(
        bookingId: bookingId,
        shopId: '${booking['shopId'] ?? ''}',
        loadOverride: loadOverride,
        saveOverride: saveOverride,
      ),
    ),
  );
}

class _PolicyDialog extends StatefulWidget {
  const _PolicyDialog({
    required this.bookingId,
    required this.shopId,
    this.loadOverride,
    this.saveOverride,
  });
  final LoadCarePolicy? loadOverride;
  final SaveCarePolicy? saveOverride;
  final String bookingId, shopId;
  @override
  State<_PolicyDialog> createState() => _PolicyDialogState();
}

class _PolicyDialogState extends State<_PolicyDialog> {
  BookingCareEntryPolicy policy = const BookingCareEntryPolicy();
  bool loading = true, saving = false, owner = false;
  String? error;
  late bool reports;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      if (widget.loadOverride != null) {
        final value = await widget.loadOverride!();
        policy = value.policy;
        owner = value.canEdit;
        reports = policy.dailyReportSameDay;
        if (mounted) setState(() => loading = false);
        return;
      }
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('請先登入');
      final docs = await Future.wait([
        FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.bookingId)
            .get(),
        FirebaseFirestore.instance.collection('shops').doc(widget.shopId).get(),
        FirebaseFirestore.instance
            .collection('shop_members')
            .doc('${widget.shopId}_$uid')
            .get(),
      ]);
      final booking = docs[0].data();
      if (booking == null) throw StateError('找不到訂單');
      final member = docs[2].data();
      owner =
          docs[1].data()?['ownerUid'] == uid ||
          (member?['role'] == 'owner' && member?['active'] != false) ||
          const [
            'LTk2AdDOAIVGhlkt97fnbD5TXIf1',
            '7FNrECQeqAca9Vu8lBBzTSdcJcg1',
          ].contains(uid);
      policy = BookingCareEntryPolicy.fromBooking(booking);
      reports = policy.dailyReportSameDay;
      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '無法讀取設定：$e';
          loading = false;
          owner = false;
        });
      }
    }
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (widget.saveOverride != null) {
        await widget.saveOverride!({
          'medicationOneHour': true,
          'serviceOneHour': true,
          'dailyReportSameDay': reports,
        }, policy.revision);
      } else {
        await FirebaseFunctions.instanceFor(
          region: 'asia-east1',
        ).httpsCallable('saveBookingCareEntryPolicy').call({
          'bookingId': widget.bookingId,
          'expectedRevision': policy.revision,
          'policy': {
            'medicationOneHour': true,
            'serviceOneHour': true,
            'dailyReportSameDay': reports,
          },
        });
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e is FirebaseFunctionsException
              ? (e.message ?? '儲存失敗')
              : '儲存失敗：$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      title: const Text('本筆防呆設定'),
      content: SizedBox(
        width: 460,
        child: loading
            ? const Center(heightFactor: 2, child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '只套用這筆訂單，不影響其他訂單。',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (error == null || saving || owner) ...[
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.schedule_outlined),
                        title: Text('用藥與定時照護：提前 1 小時開放'),
                        subtitle: Text('固定規則，無須設定。實際執行時間不可晚於現在。'),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('每日回報限制提前填寫'),
                        subtitle: const Text('當日開放，入住中可補填漏掉的回報；關閉可提前填未來服務場次。'),
                        value: reports,
                        onChanged: owner && !saving
                            ? (v) => setState(() => reports = v)
                            : null,
                      ),
                      TextButton(
                        onPressed: owner && !saving
                            ? () => setState(() {
                                reports = true;
                              })
                            : null,
                        child: const Text('恢復預設'),
                      ),
                      const Text(
                        '每日回報在退房或結清後整筆鎖定；用藥與定時照護仍固定提前一小時開放。',
                        style: TextStyle(fontSize: 12),
                      ),
                      if (!owner) const Text('僅店主可儲存調整。'),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: loading || saving || !owner ? null : save,
          child: Text(saving ? '儲存中…' : '儲存設定'),
        ),
      ],
    ),
  );
}
