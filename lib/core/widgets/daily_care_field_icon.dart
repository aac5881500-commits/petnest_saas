import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/daily_care_setting_model.dart';

class DailyCareFieldIcon extends StatelessWidget {
  const DailyCareFieldIcon({
    super.key,
    required this.fieldKey,
    required this.setting,
    this.size = 20,
    this.monochrome = false,
    this.color = const Color(0xFF79543B),
  });
  final String fieldKey;
  final DailyCareSettingModel setting;
  final double size;
  final bool monochrome;
  final Color color;
  static const labels = <String, String>{
    'temperature': '溫度',
    'humidity': '濕度',
    'stool': '大便',
    'urine': '尿尿',
    'water': '飲水',
    'dryFood': '飼料',
    'wetFood': '罐頭',
    'snack': '零食',
    'wandToy': '逗貓棒',
    'scratchBoard': '貓抓板',
    'jumpPlatform': '貓跳台',
    'toyBall': '玩具球',
    'catHouse': '貓屋',
    'catnip': '貓薄荷',
    'silverVine': '木天蓼',
    'catGrass': '貓草',
    'generalNote': '管家小記',
    'litterBox': '大小便狀況',
    'photo': '回報照片',
  };
  static String asset(String key) =>
      'assets/daily_care/illustrations/item_$key.svg';
  @override
  Widget build(BuildContext context) {
    DailyCareCustomField? custom;
    for (final field in setting.customFields) {
      if (field.id == fieldKey) {
        custom = field;
        break;
      }
    }
    final key = custom?.iconKey.isNotEmpty == true ? custom!.iconKey : fieldKey;
    final fallback = labels.containsKey(key)
        ? SvgPicture.asset(
            asset(key),
            width: size,
            height: size,
            colorFilter: monochrome
                ? ColorFilter.mode(color, BlendMode.srcIn)
                : null,
          )
        : Icon(Icons.image_outlined, size: size, color: color);
    return SizedBox(
      key: ValueKey('care-field-icon-$fieldKey'),
      width: size,
      height: size,
      child: custom?.iconUrl.isNotEmpty == true
          ? Image.network(
              custom!.iconUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, e, s) => fallback,
            )
          : fallback,
    );
  }
}
