import 'package:flutter/material.dart';
import '../../../core/models/home_theme_model.dart';
import '../../../core/models/shop_frontend_theme.dart';

/// Platform-owned visual identity. No shop document or appearance subscription.
class MemberPlatformStyle {
  static const home = HomeThemeModel(
    backgroundColorValue: 0xFFF8F6F3,
    cardColorValue: 0xFFFFFFFF,
    cardBorderColorValue: 0xFFEAE5DF,
    primaryColorValue: 0xFFE36D4F,
    textColorValue: 0xFF342E3E,
    secondaryTextColorValue: 0xFF807988,
  );
  static final frontend = ShopFrontendTheme.fromHome(home);
  static const background = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFF7EF), Color(0xFFF7F5FA), Color(0xFFF5F8F5)],
      stops: [0, 0.52, 1],
    ),
  );
}

class MemberPlatformScope extends StatelessWidget {
  const MemberPlatformScope({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ShopFrontendThemeInherited(
    theme: MemberPlatformStyle.frontend,
    child: Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: MemberPlatformStyle.home.primaryColor,
          brightness: Brightness.light,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: MemberPlatformStyle.home.backgroundColor,
        dividerColor: MemberPlatformStyle.home.cardBorderColor,
        appBarTheme: AppBarTheme(
          backgroundColor: MemberPlatformStyle.home.backgroundColor,
          foregroundColor: MemberPlatformStyle.home.textColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: child,
    ),
  );
}

class MemberStorefrontReturnLink extends StatelessWidget
    implements PreferredSizeWidget {
  const MemberStorefrontReturnLink({super.key, required this.shopName});
  final String shopName;

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    final label = '回到 $shopName';
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

class MemberPlatformHeading extends StatelessWidget {
  const MemberPlatformHeading({
    super.key,
    this.title = '毛孩日常，都在這裡。',
    this.subtitle = '訂單、照護與會員權益，都在這裡。',
  });
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 20, bottom: 18),
    padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PETNEST  /  MEMBER CLUB',
                style: TextStyle(
                  color: Color(0xFFE36D4F),
                  fontSize: 10,
                  letterSpacing: 1.7,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF342E3E),
                  fontSize: 25,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF807988),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Transform.rotate(
          angle: -0.2,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFF6E4DA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pets_rounded,
              size: 29,
              color: Color(0xFFE36D4F),
            ),
          ),
        ),
      ],
    ),
  );
}
