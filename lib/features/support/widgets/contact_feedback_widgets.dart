import 'package:flutter/material.dart';
import '../contact_case_labels.dart';

Color contactAccent(String category) => switch (category) {
  '功能建議' => const Color(0xFF247657),
  '排版建議' => const Color(0xFF7354AE),
  'BUG 回報' => const Color(0xFFB94C37),
  _ => const Color(0xFF3A689E),
};
Color contactTint(String category) => switch (category) {
  '功能建議' => const Color(0xFFE6F4EB),
  '排版建議' => const Color(0xFFF0E8FC),
  'BUG 回報' => const Color(0xFFFFEAE3),
  _ => const Color(0xFFE8F1FF),
};
IconData contactIcon(String category) => switch (category) {
  '功能建議' => Icons.lightbulb_outline_rounded,
  '排版建議' => Icons.dashboard_customize_outlined,
  'BUG 回報' => Icons.bug_report_outlined,
  _ => Icons.headset_mic_outlined,
};

IconData contactTopicIcon(String category, int index) {
  final icons = switch (category) {
    '功能建議' => [
      Icons.calendar_month_outlined,
      Icons.pets_outlined,
      Icons.insights_outlined,
      Icons.lightbulb_outline_rounded,
    ],
    '排版建議' => [
      Icons.smartphone_outlined,
      Icons.desktop_windows_outlined,
      Icons.route_outlined,
      Icons.palette_outlined,
    ],
    'BUG 回報' => [
      Icons.calendar_month_outlined,
      Icons.credit_card_outlined,
      Icons.pets_outlined,
      Icons.notifications_none_rounded,
      Icons.devices_outlined,
      Icons.more_horiz_rounded,
    ],
    _ => [
      Icons.manage_accounts_outlined,
      Icons.storefront_outlined,
      Icons.receipt_long_outlined,
      Icons.headset_mic_outlined,
    ],
  };
  return icons[index % icons.length];
}

class ContactFeedbackOverview extends StatelessWidget {
  const ContactFeedbackOverview({super.key, required this.onCreate});
  final ValueChanged<String> onCreate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF0E7FB), Color(0xFFFAF2EB)],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PETNEST · 店主共創',
                    style: TextStyle(
                      color: Color(0xFF806B96),
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '一起讓平台更好用',
                    style: TextStyle(
                      color: Color(0xFF392850),
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '你的每個想法，都是改善的起點。',
                    style: TextStyle(color: Color(0xFF796886), height: 1.6),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Transform.rotate(
              angle: -0.15,
              child: const Icon(
                Icons.pets_rounded,
                color: Color(0xFFA38AB9),
                size: 45,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const Text(
        '今天想告訴我們什麼？',
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: Color(0xFF2E3044),
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          // Large text remains readable by switching to a single column.
          final columns =
              constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(14) > 21
              ? 1
              : constraints.maxWidth >= 780
              ? 4
              : 2;
          final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final category in contactFeedbackGroups)
                SizedBox(
                  width: width,
                  child: Material(
                    color: contactTint(category),
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey('feedback-group-$category'),
                      onTap: () => onCreate(category),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                contactIcon(category),
                                color: contactAccent(category),
                                size: 27,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              contactGroupTitle(category),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF303044),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              switch (category) {
                                '功能建議' => '分享想新增的功能',
                                '排版建議' => '讓畫面與操作更順手',
                                'BUG 回報' => '回報錯誤與異常',
                                _ => '帳號、訂單與付款諮詢',
                              },
                              style: TextStyle(
                                color: contactAccent(category),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text(
                                  '選擇主題',
                                  style: TextStyle(
                                    color: contactAccent(category),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                  color: contactAccent(category),
                                ),
                              ],
                            ),
                          ],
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
  );
}

class ContactFeedbackSteps extends StatelessWidget {
  const ContactFeedbackSteps({super.key, required this.filling});
  final bool filling;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(
          filling ? Icons.check_circle_rounded : Icons.looks_one_rounded,
          size: 23,
          color: const Color(0xFF8465B1),
        ),
        const Text(
          '選擇類型',
          style: TextStyle(
            color: Color(0xFF776787),
            fontWeight: FontWeight.w600,
          ),
        ),
        const Icon(
          Icons.arrow_forward_rounded,
          size: 17,
          color: Color(0xFFBDB3C9),
        ),
        Icon(
          Icons.looks_two_rounded,
          size: 23,
          color: filling ? const Color(0xFF7354AE) : const Color(0xFFCDC5D6),
        ),
        Text(
          '填寫內容',
          style: TextStyle(
            color: filling ? const Color(0xFF55406F) : const Color(0xFF9E93AA),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class ContactFeedbackTopics extends StatelessWidget {
  const ContactFeedbackTopics({
    super.key,
    required this.category,
    required this.onSelected,
  });
  final String category;
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: contactTint(category),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Icon(
              contactIcon(category),
              size: 35,
              color: contactAccent(category),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category == 'BUG 回報' ? '哪裡遇到問題？' : '想和我們聊哪個主題？',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF343044),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '先選擇類型，幫助平台更快了解你的需求。',
                    style: TextStyle(color: Color(0xFF796F81), height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const ContactFeedbackSteps(filling: false),
      for (final (index, topic) in contactSubcategories(category).indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
              side: const BorderSide(color: Color(0xFFECE7EF)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('feedback-topic-${topic.$1}'),
              onTap: () => onSelected(topic.$1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: contactTint(category),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        contactTopicIcon(category, index),
                        color: contactAccent(category),
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic.$1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: Color(0xFF333044),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            topic.$2,
                            style: const TextStyle(
                              color: Color(0xFF8B8091),
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF9F92AE),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (category == '排版建議')
        ContactFeedbackGuidance(category: category)
      else
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            category == 'BUG 回報' ? '附上操作步驟與截圖，能加快確認。' : '每一份建議都會成為平台評估改善的參考。',
            style: const TextStyle(color: Color(0xFF8B8091), height: 1.6),
          ),
        ),
    ],
  );
}

class ContactFeedbackSection extends StatelessWidget {
  const ContactFeedbackSection({
    super.key,
    required this.number,
    required this.title,
    required this.children,
  });
  final String number;
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFEDE7F0)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x067354AE),
          blurRadius: 15,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E8FC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                number,
                style: const TextStyle(
                  color: Color(0xFF7354AE),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF393247),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        ...children,
      ],
    ),
  );
}

class ContactFeedbackGuidance extends StatelessWidget {
  const ContactFeedbackGuidance({super.key, required this.category});
  final String category;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: category == '排版建議'
          ? const Color(0xFFFFF3DD)
          : const Color(0xFFF0EBF8),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category == '排版建議' ? '排版調整須知' : '送出前的小提醒',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF655174),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          category == '排版建議'
              ? contactLayoutNotice
              : category == 'BUG 回報'
              ? '平台將確認問題，並在此案件回覆你。你可以隨時回到案件補充資訊。'
              : '平台會綜合店主意見與需求評估；提出建議不代表一定採用或承諾完成時間。',
          style: const TextStyle(
            color: Color(0xFF796C85),
            height: 1.6,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}
