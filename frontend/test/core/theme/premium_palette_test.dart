import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:top_coffee_pos/core/theme/app_colors.dart';

double contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final pairs = <String, List<Color>>{
    'Light primary button': [
      Colors.white,
      const Color(0xFF214E3B),
    ],
    'Dark primary button': [
      const Color(0xFF152D20),
      const Color(0xFFA9D5B8),
    ],
    'Light main text': [
      AppColors.ink,
      AppColors.cream,
    ],
    'Light secondary text': [
      AppColors.muted,
      AppColors.cream,
    ],
    'Light card text': [
      AppColors.ink,
      AppColors.white,
    ],
    'Dark main text': [
      AppColors.darkText,
      AppColors.night,
    ],
    'Dark secondary text': [
      AppColors.darkMuted,
      AppColors.darkSurface,
    ],
    'Dark card text': [
      AppColors.darkText,
      AppColors.darkSurface,
    ],
    'Navigation text': [
      AppColors.white,
      AppColors.espresso,
    ],
    'Navigation gold accent': [
      AppColors.caramel,
      AppColors.espresso,
    ],
    'Light success text': [
      AppColors.success,
      AppColors.white,
    ],
    'Light error text': [
      AppColors.error,
      AppColors.white,
    ],
    'Light warning text': [
      AppColors.warning,
      AppColors.white,
    ],
    'Dark success text': [
      AppColors.darkSuccess,
      AppColors.darkSurface,
    ],
    'Dark error text': [
      AppColors.darkError,
      AppColors.darkSurface,
    ],
    'Dark warning text': [
      AppColors.darkWarning,
      AppColors.darkSurface,
    ],
  };

  for (final entry in pairs.entries) {
    test('${entry.key} meets AA text contrast', () {
      final ratio = contrast(entry.value[0], entry.value[1]);

      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '${entry.key}: ${ratio.toStringAsFixed(2)}:1 contrast',
      );
    });
  }

  test('Receipt ink remains black', () {
    expect(AppColors.receiptInk, Colors.black);
  });
}
