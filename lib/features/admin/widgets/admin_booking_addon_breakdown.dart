import 'package:flutter/material.dart';
import '../../../core/utils/safe_parse.dart';
import '../../booking/widgets/booking_detail/booking_detail_explanations.dart'
    show addonExplanation;

/// Order snapshots only: these amounts are already included in the quote.
class AdminBookingAddonBreakdown extends StatelessWidget {
  const AdminBookingAddonBreakdown({super.key, required this.booking});
  final Map<String, dynamic> booking;
  @override
  Widget build(BuildContext context) {
    final addons = SafeParse.parseMapList(booking['addons'])
        .where(
          (addon) =>
              addon['type'] != 'medication' && addon['id'] != 'medication',
        )
        .toList();
    if (addons.isEmpty) return const SizedBox.shrink();
    final pets = SafeParse.parseMapList(booking['pets']);
    int amount(Map<String, dynamic> addon) => SafeParse.parseMoney(
      addon['total'] ??
          addon['amount'] ??
          (SafeParse.parseMoney(addon['price']) *
              SafeParse.parseMoney(addon['count'] ?? addon['quantity'] ?? 1)),
    );
    final subtotal = addons.fold<int>(0, (sum, addon) => sum + amount(addon));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          initiallyExpanded: true,
          title: Text(
            '原報價內含加購・${addons.length} 項',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          subtitle: Text('加購小計 NT\$ $subtotal・已含原報價，不另加收'),
          children: [
            for (final addon in addons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            SafeParse.parseString(
                                  addon['name'] ?? addon['label'],
                                ).isEmpty
                                ? '加購服務'
                                : SafeParse.parseString(
                                    addon['name'] ?? addon['label'],
                                  ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('NT\$ ${amount(addon)}'),
                      ],
                    ),
                    if (addonExplanation(addon, pets).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          addonExplanation(addon, pets),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const Text(
              '以上為原訂單加購內容；折扣後原報價及最終應收，以結算列示金額為準。',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
