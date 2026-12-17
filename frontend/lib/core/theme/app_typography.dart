import 'package:flutter/material.dart';

/// Shared typography for the permanent Coffee Studio design.
abstract final class AppTypography {
  static const fontFamily = 'Inter';
  static const fontFallback = ['TopCoffeeReceiptKhmer'];

  static const _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme build(TextTheme base) {
    TextStyle style(
      TextStyle? original,
      double size,
      FontWeight weight, {
      double height = 1.4,
      bool numeric = false,
    }) {
      return (original ?? const TextStyle()).copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        fontFeatures: numeric ? _tabular : null,
      );
    }

    return base.copyWith(
      displayLarge: style(
        base.displayLarge,
        40,
        FontWeight.w700,
        height: 1.25,
        numeric: true,
      ),
      displayMedium: style(
        base.displayMedium,
        36,
        FontWeight.w700,
        height: 1.25,
        numeric: true,
      ),
      displaySmall: style(
        base.displaySmall,
        32,
        FontWeight.w700,
        height: 1.25,
        numeric: true,
      ),
      headlineLarge: style(
        base.headlineLarge,
        28,
        FontWeight.w700,
        height: 1.3,
      ),
      headlineMedium: style(
        base.headlineMedium,
        24,
        FontWeight.w700,
        height: 1.3,
      ),
      headlineSmall: style(
        base.headlineSmall,
        20,
        FontWeight.w600,
      ),
      titleLarge: style(
        base.titleLarge,
        22,
        FontWeight.w700,
        height: 1.3,
      ),
      titleMedium: style(
        base.titleMedium,
        16,
        FontWeight.w600,
      ),
      titleSmall: style(
        base.titleSmall,
        14,
        FontWeight.w600,
      ),
      bodyLarge: style(
        base.bodyLarge,
        16,
        FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: style(
        base.bodyMedium,
        14,
        FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: style(
        base.bodySmall,
        12,
        FontWeight.w400,
        height: 1.45,
      ),
      labelLarge: style(
        base.labelLarge,
        14,
        FontWeight.w600,
      ),
      labelMedium: style(
        base.labelMedium,
        12,
        FontWeight.w600,
      ),
      labelSmall: style(
        base.labelSmall,
        11,
        FontWeight.w500,
      ),
    );
  }
}
