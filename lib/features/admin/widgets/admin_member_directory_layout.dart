import 'package:flutter/material.dart';

class AdminMemberDirectoryStyle {
  static const background = Color(0xFFF5F7FA),
      ink = Color(0xFF243248),
      muted = Color(0xFF718096),
      line = Color(0xFFE3E8EF),
      primary = Color(0xFF238BA1);
  static ThemeData theme(BuildContext context) => Theme.of(context).copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dividerColor: line,
  );
}

class AdminMemberDirectoryHeader extends StatelessWidget {
  const AdminMemberDirectoryHeader({super.key});
  static const flexes = [5, 4, 1, 1, 2, 3];
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFEDF1F6),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          for (var i = 0; i < flexes.length; i++)
            Expanded(
              flex: flexes[i],
              child: Text(
                ['會員', '聯絡資料', '寵物', '訂單', '最近預約', '身分與狀態'][i],
                style: const TextStyle(
                  color: AdminMemberDirectoryStyle.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 24),
        ],
      ),
    ),
  );
}

class AdminMemberDirectoryRow extends StatelessWidget {
  const AdminMemberDirectoryRow({
    super.key,
    required this.avatar,
    required this.name,
    required this.phone,
    required this.email,
    required this.pets,
    required this.bookings,
    required this.date,
    required this.badges,
    required this.onTap,
  });
  final Widget avatar;
  final String name, phone, email, pets, bookings, date;
  final List<Widget> badges;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide =
          c.maxWidth >= 900 && MediaQuery.textScalerOf(context).scale(1) <= 1.4;
      Widget text(String value, {bool bold = false}) => Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          color: AdminMemberDirectoryStyle.ink,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        ),
      );
      return Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          hoverColor: const Color(0xFFEFF8FA),
          child: Container(
            constraints: BoxConstraints(minHeight: wide ? 70 : 94),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AdminMemberDirectoryStyle.line),
              ),
            ),
            child: wide
                ? Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Row(
                          children: [
                            avatar,
                            const SizedBox(width: 12),
                            Expanded(child: text(name, bold: true)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            text(phone),
                            if (email.isNotEmpty)
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminMemberDirectoryStyle.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(child: text(pets)),
                      Expanded(child: text(bookings)),
                      Expanded(flex: 2, child: text(date)),
                      Expanded(
                        flex: 3,
                        child: Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: badges,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                        color: AdminMemberDirectoryStyle.muted,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            text(name, bold: true),
                            const SizedBox(height: 4),
                            text(phone),
                            const SizedBox(height: 5),
                            Text(
                              '寵物 $pets  ·  訂單 $bookings  ·  $date',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminMemberDirectoryStyle.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(spacing: 5, runSpacing: 4, children: badges),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AdminMemberDirectoryStyle.muted,
                      ),
                    ],
                  ),
          ),
        ),
      );
    },
  );
}

/// Uses all available width; readable lanes replace oversized full-width panels.
class AdminMemberDetailWorkspace extends StatelessWidget {
  const AdminMemberDetailWorkspace({
    super.key,
    required this.overview,
    required this.sections,
  });
  final Widget overview;
  final List<Widget> sections;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final desktop =
          c.maxWidth >= 1100 && MediaQuery.textScalerOf(context).scale(1) < 1.5;
      Widget content(double width) {
        final columns = width >= 1100 ? 2 : 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var lane = 0; lane < columns; lane++) ...[
              if (lane > 0) const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = lane; i < sections.length; i += columns)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: sections[i],
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      }

      if (!desktop) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [overview, const SizedBox(height: 16), content(c.maxWidth)],
        );
      }
      final side = c.maxWidth >= 1600 ? 400.0 : 360.0;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: side, child: overview),
          const SizedBox(width: 20),
          Expanded(child: content(c.maxWidth - side - 20)),
        ],
      );
    },
  );
}
