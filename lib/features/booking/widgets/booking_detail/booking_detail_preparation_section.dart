import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import 'package:petnest_saas/features/booking/models/pre_arrival_shortcut.dart';
import 'package:firebase_auth/firebase_auth.dart';
// 檔案名稱：lib/features/booking/widgets/booking_detail/booking_detail_preparation_section.dart
// 功能說明：下一步／入住前事項：入住前準備、條款、付款。

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/pre_arrival_guide_model.dart';
import 'package:petnest_saas/features/booking/pages/pre_arrival_guide_page.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_ui.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';

class BookingDetailPreparationSection extends StatelessWidget {
  const BookingDetailPreparationSection({
    super.key,
    required this.view,
    required this.onOpenTerms,
    required this.onOpenPayment,
  });

  final BookingDetailViewData view;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPayment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2),
          child: Text(
            view.stayDataComplete ? '入住資料已完成' : '下一步／入住前事項',
            style: TextStyle(
              fontSize: BookingDetailUi.sectionTitleSize,
              fontWeight: FontWeight.w700,
              color: BookingDetailUi.of(context).text,
            ),
          ),
        ),
        BookingDetailEntryRow(
          icon: Icons.gavel_outlined,
          title: view.isDaycare ? '安親條款' : '住宿條款',
          subtitle: switch (view.termsState) {
            BookingDetailTermsState.confirmed =>
              '已確認 v${view.termsVersion}${view.termsAcceptedAt == null ? '' : '・${view.formatDateTime(view.termsAcceptedAt)}'}',
            BookingDetailTermsState.needsReconfirm => '條款已更新，請重新確認',
            BookingDetailTermsState.unconfirmed => '尚未確認條款',
          },
          done: view.termsState == BookingDetailTermsState.confirmed,
          badge: view.termsState == BookingDetailTermsState.confirmed
              ? null
              : (view.termsState == BookingDetailTermsState.needsReconfirm
                    ? '待完成'
                    : '必填'),
          onTap: onOpenTerms,
        ),
        if (!view.depositRequirementComplete)
          BookingDetailEntryRow(
            icon: Icons.payments_outlined,
            title: '尚未付款',
            subtitle: view.paymentProgressSubtitle,
            badge: '待完成',
            onTap: onOpenPayment,
          )
        else
          BookingDetailEntryRow(
            icon: Icons.payments_outlined,
            title: '付款',
            subtitle: view.paymentProgressSubtitle,
            done: view.isPaidInFull,
            onTap: onOpenPayment,
          ),
      ],
    );
  }
}

class BookingDetailGuideEntry extends StatelessWidget {
  const BookingDetailGuideEntry({
    super.key,
    required this.view,
    required this.guide,
  });

  final BookingDetailViewData view;
  final PreArrivalGuideModel? guide;

  @override
  Widget build(BuildContext context) {
    final currentGuide = guide;
    if (currentGuide == null ||
        !currentGuide.hasCustomerContent ||
        !PreArrivalShortcut.canPrepare(view)) {
      return const SizedBox.shrink();
    }
    return BookingDetailEntryRow(
      icon: Icons.checklist_outlined,
      title: currentGuide.displayTitle,
      subtitle: '查看準備清單、勾選已備妥物品',
      onTap: () {
        final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final shortcut = PreArrivalShortcut(uid, view.shopId, view.docId);
        Navigator.push(
          context,
          storefrontPageRoute<void>(
            context,
            builder: (_) => PreArrivalGuidePage(
              guide: currentGuide,
              progressScope: uid.isEmpty ? null : shortcut.scope,
              shortcut:
                  uid.isNotEmpty &&
                      view.shopId.isNotEmpty &&
                      PreArrivalShortcut.eligible(view)
                  ? shortcut
                  : null,
            ),
          ),
        );
      },
    );
  }
}
