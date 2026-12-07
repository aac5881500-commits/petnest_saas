import 'package:flutter/material.dart';

class ShopChatStyle {
  static const accent = Color(0xFF397C70);
  static const ink = Color(0xFF243D38);
  static const muted = Color(0xFF7A8C87);
  static const mist = Color(0xFFEAF3EF);
  static ThemeData theme(ThemeData base) => base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      onPrimary: Colors.white,
      primaryContainer: mist,
      onPrimaryContainer: ink,
      surface: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: const Color(0xFFF1F6F3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF90BAAE)),
      ),
    ),
  );
}

class ShopChatBackdrop extends StatelessWidget {
  const ShopChatBackdrop({
    super.key,
    required this.child,
    this.conversation = false,
  });
  final Widget child;
  final bool conversation;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: conversation
            ? const [Color(0xFFF3F8F4), Color(0xFFF8F7F1)]
            : const [Color(0xFFE9F2EF), Color(0xFFF7F9F5), Color(0xFFF5EFE6)],
      ),
    ),
    child: CustomPaint(painter: _ChatTexture(), child: child),
  );
}

class _ChatTexture extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x0B397C70);
    for (double x = 18; x < size.width; x += 28) {
      for (double y = 18; y < size.height; y += 28) {
        canvas.drawCircle(Offset(x, y), .8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ChatTexture oldDelegate) => false;
}

class ShopChatFilters extends StatelessWidget {
  const ShopChatFilters({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F4F1),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        for (final item in [
          ('inbox', '最近', Icons.forum_outlined),
          ('unread', '未讀', Icons.mark_chat_unread_outlined),
          ('archived', '封存', Icons.inventory_2_outlined),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: value == item.$1
                    ? ShopChatStyle.accent
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChanged(item.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.$3,
                          size: 15,
                          color: value == item.$1
                              ? Colors.white
                              : ShopChatStyle.muted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: value == item.$1
                                ? Colors.white
                                : ShopChatStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class ShopChatWelcome extends StatelessWidget {
  const ShopChatWelcome({super.key, required this.onFindMember});
  final VoidCallback onFindMember;
  @override
  Widget build(BuildContext context) => ShopChatBackdrop(
    conversation: true,
    child: Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 144,
                height: 126,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: -.16,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCECE3),
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: .1,
                      child: Container(
                        width: 94,
                        height: 94,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14397C70),
                              blurRadius: 22,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.forum_rounded,
                          size: 40,
                          color: ShopChatStyle.accent,
                        ),
                      ),
                    ),
                    const Positioned(
                      right: 3,
                      bottom: 4,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Color(0xFFF0DEBE),
                        child: Icon(
                          Icons.pets_rounded,
                          size: 20,
                          color: Color(0xFF9F8158),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '選位會員，開始聊天',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: ShopChatStyle.ink,
                  letterSpacing: .4,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '回覆客戶的關心，也可以主動聯繫店內會員。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ShopChatStyle.muted,
                  fontSize: 14,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onFindMember,
                icon: const Icon(Icons.add_comment_rounded, size: 18),
                label: const Text('找會員聊天'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
