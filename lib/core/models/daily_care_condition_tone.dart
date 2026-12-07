import 'package:flutter/material.dart';

/// Shared observational status colors. Low/high are cues, not diagnoses.
class DailyCareConditionTone {
  DailyCareConditionTone._();
  static Color? colorFor(String value) => switch (value.trim()) {
    '正常' => const Color(0xFF207245),
    '異常' => const Color(0xFFB3261E),
    '偏少' => const Color(0xFF966000),
    '偏多' => const Color(0xFFB94A12),
    _ => null,
  };
  static Color? fillFor(String value) => switch (value.trim()) {
    '正常' => const Color(0xFFE8F4EC),
    '異常' => const Color(0xFFFCECEB),
    '偏少' => const Color(0xFFFFF4D8),
    '偏多' => const Color(0xFFFFEDE1),
    _ => null,
  };
  static IconData? directionFor(String value) => switch (value.trim()) {
    '偏少' => Icons.arrow_downward_rounded,
    '偏多' => Icons.arrow_upward_rounded,
    _ => null,
  };
}
