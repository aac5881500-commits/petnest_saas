import 'package:flutter/material.dart';
import '../models/daily_care_condition_tone.dart';

class DailyCareConditionText extends StatelessWidget {
  const DailyCareConditionText(
    this.value, {
    super.key,
    required this.style,
    this.semanticColor = true,
  });
  final String value;
  final TextStyle style;
  final bool semanticColor;
  @override
  Widget build(BuildContext context) {
    final color = semanticColor ? DailyCareConditionTone.colorFor(value) : null;
    final resolved = style.copyWith(color: color ?? style.color);
    return Text(value, maxLines: 1, softWrap: false, style: resolved);
  }
}
