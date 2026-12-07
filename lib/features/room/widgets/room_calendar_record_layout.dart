import 'package:flutter/material.dart';

/// The standalone room calendar uses a compact month and a nearby action rail.
class RoomCalendarRecordLayout extends StatelessWidget {
  const RoomCalendarRecordLayout({
    super.key,
    required this.header,
    required this.month,
    required this.details,
    required this.legend,
  });
  final Widget header, month, legend;
  final List<Widget> details;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 1000;
      return SingleChildScrollView(
        padding: wide ? const EdgeInsets.all(20) : EdgeInsets.zero,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (wide) ...[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [month, legend],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: details,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  month,
                  ...details,
                  legend,
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
