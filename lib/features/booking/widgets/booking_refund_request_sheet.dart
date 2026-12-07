import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/core/services/shop_contact_shortcut_service.dart';
import 'package:petnest_saas/core/services/shop_policy_service.dart';

Future<void> showBookingRefundRequestSheet({
  required BuildContext context,
  required String shopId,
  required VoidCallback onGoToMessages,
  bool cancellation = false,
  bool paymentUnderReview = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => BookingCancellationNotice(
      cancellation: cancellation,
      paymentUnderReview: paymentUnderReview,
      loadPolicy: () => ShopPolicyService.instance.getRefundPolicy(shopId),
      onGoToMessages: () {
        Navigator.pop(sheetContext);
        onGoToMessages();
      },
      onContactShop: () async {
        Navigator.pop(sheetContext);
        if (!context.mounted) return;
        await ShopContactShortcutService.instance.contactShop(
          context: context,
          shopId: shopId,
        );
      },
    ),
  );
}

class BookingCancellationNotice extends StatefulWidget {
  const BookingCancellationNotice({
    super.key,
    required this.loadPolicy,
    required this.onGoToMessages,
    required this.onContactShop,
    this.cancellation = true,
    this.paymentUnderReview = false,
  });

  final Future<Map<String, dynamic>?> Function() loadPolicy;
  final VoidCallback onGoToMessages;
  final VoidCallback onContactShop;
  final bool cancellation;
  final bool paymentUnderReview;

  @override
  State<BookingCancellationNotice> createState() =>
      _BookingCancellationNoticeState();
}

class _BookingCancellationNoticeState extends State<BookingCancellationNotice> {
  late final Future<Map<String, dynamic>?> _policy = widget.loadPolicy();

  @override
  Widget build(BuildContext context) {
    final theme = ShopFrontendTheme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.cancellation ? '取消訂單・請聯絡店家' : '退款處理・請聯絡店家',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: theme.text,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.paymentUnderReview
                              ? '你已回傳付款資料，目前由店家核對中。如需取消，請先聯絡店家確認付款及退款處理。'
                              : '如需取消或申請退款，請先聯絡店家核對訂單與收款紀錄，由店家協助辦理。',
                          style: TextStyle(color: theme.text, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '本視窗提供店家公告與聯絡入口。取消是否成立、可退金額及處理時間，請與店家確認。',
                        style: TextStyle(color: theme.muted, height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        '店家取消與退款公告',
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FutureBuilder<Map<String, dynamic>?>(
                        future: _policy,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Text('正在讀取店家公告…');
                          }
                          if (snapshot.hasError) {
                            return const Text('公告暫時無法讀取，請直接聯絡店家索取取消及退款說明。');
                          }
                          final policy = snapshot.data;
                          final body = (policy?['body'] ?? '')
                              .toString()
                              .trim();
                          if (policy == null ||
                              policy['enabled'] == false ||
                              body.isEmpty) {
                            return const Text('店家尚未提供取消與退款公告，請聯絡店家確認處理方式。');
                          }
                          final title = (policy['title'] ?? '')
                              .toString()
                              .trim();
                          final description = (policy['description'] ?? '')
                              .toString()
                              .trim();
                          final version =
                              policy['refundPolicyVersion'] ??
                              policy['version'];
                          final rawAt = policy['updatedAt'];
                          String updated = '';
                          if (rawAt is Timestamp) {
                            final at = rawAt.toDate().toUtc().add(
                              const Duration(hours: 8),
                            );
                            updated = '更新 ${at.year}/${at.month}/${at.day}';
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (title.isNotEmpty)
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (version != null || updated.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    [
                                      if (version != null) '目前公告 v$version',
                                      if (updated.isNotEmpty) updated,
                                    ].join('・'),
                                    style: TextStyle(
                                      color: theme.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              if (description.isNotEmpty) ...[
                                Text(
                                  description,
                                  style: const TextStyle(height: 1.5),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                body,
                                style: TextStyle(
                                  height: 1.6,
                                  color: theme.text,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: widget.onContactShop,
                child: const Text('聯絡店家'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: widget.onGoToMessages,
                child: const Text('前往訂單留言'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
