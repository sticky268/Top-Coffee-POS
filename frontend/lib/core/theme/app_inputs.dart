import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Shared input styles for the Coffee Studio design system.
abstract final class AppInputs {
  static OutlineInputBorder border(
    Color color, {
    double width = 1,
  }) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(
          color: color,
          width: width,
        ),
      );

  static InputDecorationTheme build(ColorScheme colors) => InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: border(colors.outlineVariant),
        enabledBorder: border(colors.outlineVariant),
        focusedBorder: border(
          colors.primary,
          width: 1.5,
        ),
        disabledBorder: border(
          colors.onSurface.withValues(alpha: 0.12),
        ),
        errorBorder: border(colors.error),
        focusedErrorBorder: border(
          colors.error,
          width: 1.5,
        ),
        hintStyle: TextStyle(
          color: colors.onSurfaceVariant,
        ),
      );
}
