import 'package:flutter/material.dart';
import '../../core/utils/safe_parse.dart';

/// Compact read-only order medication viewer; only the selected tab scrolls.
class MedicationArrangementTabs extends StatelessWidget {
  const MedicationArrangementTabs({
    super.key,
    required this.medication,
    required this.earlyCheckout,
    required this.records,
    required this.arrangement,
    required this.fees,
  });
  final Map<String, dynamic> medication;
  final bool earlyCheckout;
  final Widget records, arrangement, fees;
  @override
  Widget build(BuildContext context) {
    final finalized = medication['finalized'] == true;
    final estimate = SafeParse.parseMap(medication['estimate']);
    final value = finalized
        ? medication['finalAmount']
        : medication['agreedAmount'] ?? estimate['amount'];
    final advance = SafeParse.parseMoney(medication['advanceAmount']);
    return LayoutBuilder(
      builder: (context, bounds) {
        final height = bounds.hasBoundedHeight
            ? bounds.maxHeight
            : (MediaQuery.sizeOf(context).height * .72).clamp(360.0, 740.0);
        return SizedBox(
          height: height,
          child: DefaultTabController(
            length: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              finalized ? '最終用藥費' : '預估用藥費',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            value is num ? 'NT\$ ${value.toInt()}' : '待確認',
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFA4563D),
                            ),
                          ),
                        ],
                      ),
                      if (advance > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            '原列 NT\$ $advance${finalized && value is num ? '・差額 ${value.toInt() - advance > 0 ? '+' : ''}NT\$ ${value.toInt() - advance}' : '・已含原訂單應付'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      if (earlyCheckout)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            '提早退房・後續項目已記為未執行',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const TabBar(
                  labelColor: Color(0xFFA4563D),
                  indicatorColor: Color(0xFFA4563D),
                  unselectedLabelColor: Color(0xFF77716A),
                  tabs: [
                    Tab(text: '執行紀錄'),
                    Tab(text: '用藥安排'),
                    Tab(text: '費用明細'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        key: const PageStorageKey('med-view-records'),
                        padding: const EdgeInsets.all(12),
                        child: records,
                      ),
                      SingleChildScrollView(
                        key: const PageStorageKey('med-view-arrangement'),
                        padding: const EdgeInsets.all(12),
                        child: arrangement,
                      ),
                      SingleChildScrollView(
                        key: const PageStorageKey('med-view-fees'),
                        padding: const EdgeInsets.all(12),
                        child: fees,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
