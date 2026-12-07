import 'package:flutter/material.dart';

/// Homepage-only themes. Images remain shop data, never part of a template.
class ShopHomeTemplate {
  const ShopHomeTemplate(
    this.id,
    this.name,
    this.description,
    this.background,
    this.ink,
    this.accent,
    this.layout,
  );
  final String id, name, description, layout;
  final Color background, ink, accent;
  String get titleFont => switch (id) {
    'journal' || 'apricot' || 'nordic' => 'jfOpenHuninn',
    'olive' || 'evening' || 'album' => 'NotoSansTC',
    _ => 'NotoSerifTC',
  };
  Color get navigationBackground => switch (id) {
    'tea' => const Color(0xFF63452F),
    'olive' => const Color(0xFF68713F),
    'evening' => const Color(0xFF302720),
    'cork' => const Color(0xFF713225),
    'letterpress' => const Color(0xFF9F4330),
    'glass' => const Color(0xFF49301F),
    _ => background,
  };
  Color get navigationInk =>
      const [
        'tea',
        'olive',
        'evening',
        'cork',
        'letterpress',
        'glass',
      ].contains(id)
      ? const Color(0xFFFFF0DB)
      : ink;

  static const all = <ShopHomeTemplate>[
    ShopHomeTemplate(
      'journal',
      '01 奶油手帳',
      '手繪小細節，像自己的生活手帳',
      Color(0xFFFFF8EC),
      Color(0xFF624535),
      Color(0xFFAF6243),
      'journal',
    ),
    ShopHomeTemplate(
      'sage',
      '02 鼠尾草日光',
      '自然留白，讓店裡的日光進來',
      Color(0xFFF6F7EF),
      Color(0xFF394838),
      Color(0xFF657D55),
      'split',
    ),
    ShopHomeTemplate(
      'apricot',
      '03 杏桃日常',
      '柔和杏桃色，明亮又親切',
      Color(0xFFFFF7F1),
      Color(0xFF603E32),
      Color(0xFFBA633D),
      'banner',
    ),
    ShopHomeTemplate(
      'tea',
      '04 奶茶旅宿',
      '奶茶與可可，安靜的旅宿氣氛',
      Color(0xFFF6F0E7),
      Color(0xFF564233),
      Color(0xFF826047),
      'banner',
    ),
    ShopHomeTemplate(
      'nordic',
      '05 北歐藍灰',
      '霧藍與燕麥白，清爽舒展',
      Color(0xFFF2F6F7),
      Color(0xFF344C5C),
      Color(0xFF537C91),
      'split',
    ),
    ShopHomeTemplate(
      'olive',
      '06 橄欖陶土',
      '橄欖綠與陶土，溫暖自然',
      Color(0xFFF8F5E9),
      Color(0xFF505435),
      Color(0xFF92613F),
      'arch',
    ),
    ShopHomeTemplate(
      'cafe',
      '07 日系喫茶',
      '細線與紅棕色，帶一點復古',
      Color(0xFFFBF3E7),
      Color(0xFF613D30),
      Color(0xFF8F4935),
      'split',
    ),
    ShopHomeTemplate(
      'rose',
      '08 淡粉花園',
      '淡粉與草綠，輕柔不甜膩',
      Color(0xFFFCF5F2),
      Color(0xFF55513F),
      Color(0xFFA76365),
      'arch',
    ),
    ShopHomeTemplate(
      'evening',
      '09 暖夜小燈',
      '深暖棕與柔黃，像留了一盞燈',
      Color(0xFF302720),
      Color(0xFFF5E8D5),
      Color(0xFFE9B568),
      'banner',
    ),
    ShopHomeTemplate(
      'album',
      '10 米白相簿',
      '用乾淨的相簿版面，收藏店家風景',
      Color(0xFFFFFCF7),
      Color(0xFF494039),
      Color(0xFFA95732),
      'album',
    ),
    ShopHomeTemplate(
      'cork',
      '11 軟木佈告牆',
      '圖釘、翹角便條與斜相片，收藏店裡日常',
      Color(0xFFFFF8E8),
      Color(0xFF503625),
      Color(0xFF833D2B),
      'cork',
    ),
    ShopHomeTemplate(
      'linen',
      '12 亞麻布標',
      '亞麻織紋、縫線布邊與相片固定角',
      Color(0xFFFAF6EB),
      Color(0xFF4D4C31),
      Color(0xFF536038),
      'linen',
    ),
    ShopHomeTemplate(
      'ceramic',
      '13 陶土浮雕',
      '溫潤陶片、礦物紋理與細緻浮雕',
      Color(0xFFF7EDDC),
      Color(0xFF684A33),
      Color(0xFFB46431),
      'ceramic',
    ),
    ShopHomeTemplate(
      'desk_album',
      '14 木桌相簿',
      '木桌上攤開的相簿，留住店家風景',
      Color(0xFFFAF3E4),
      Color(0xFF55422C),
      Color(0xFF4E603D),
      'desk_album',
    ),
    ShopHomeTemplate(
      'letterpress',
      '15 復古印刷所',
      '油墨印章、撕邊相紙與古銅金屬夾',
      Color(0xFFFFF4DF),
      Color(0xFF593822),
      Color(0xFF9F4330),
      'letterpress',
    ),
    ShopHomeTemplate(
      'glass',
      '16 霧玻璃暖光',
      '透光玻璃、柔和景深與暖燈氛圍',
      Color(0xFFE9DAC3),
      Color(0xFF49301F),
      Color(0xFFA4651D),
      'glass',
    ),
  ];
  static ShopHomeTemplate? find(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }
}
