import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Presentation-only semantic tones.
/// These do not represent backend or transaction states.
enum AppStatusTone {
  neutral,
  success,
  warning,
  error,
  info,
  ready,
  plum,
}

/// Shared semantic status colors for Coffee Studio.
abstract final class AppStatusColors {
  // Darken the ink on tinted light surfaces without changing the palette.
  static Color foreground(ColorScheme colors, AppStatusTone tone) {
    final base = _base(colors, tone);
    return colors.brightness == Brightness.light
        ? Color.alphaBlend(colors.onSurface.withValues(alpha: .14), base)
        : base;
  }

  static Color _base(
    ColorScheme colors,
    AppStatusTone tone,
  ) =>
      switch (tone) {
        AppStatusTone.neutral => colors.onSurfaceVariant,
        AppStatusTone.success => AppColors.forScheme(colors, AppColors.success),
        AppStatusTone.warning => AppColors.forScheme(colors, AppColors.warning),
        AppStatusTone.error => colors.error,
        AppStatusTone.info => AppColors.forScheme(colors, AppColors.info),
        AppStatusTone.ready => AppColors.forScheme(colors, AppColors.ready),
        AppStatusTone.plum => AppColors.forScheme(colors, AppColors.plum),
      };

  static Color background(
    ColorScheme colors,
    AppStatusTone tone,
  ) =>
      Color.alphaBlend(
        _base(colors, tone).withValues(alpha: 0.08),
        colors.surface,
      );

  static Color border(
    ColorScheme colors,
    AppStatusTone tone,
  ) =>
      Color.alphaBlend(
        _base(colors, tone).withValues(alpha: 0.22),
        colors.surface,
      );
}

/// Compact, non-interactive status indicator.
///
/// The caller supplies the localized label and optional icon.
/// Business status mapping remains within the relevant feature.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppStatusTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final foreground = highContrast
        ? colors.onSurface
        : AppStatusColors.foreground(colors, tone);

    final textStyle =
        (compact ? theme.textTheme.labelSmall : theme.textTheme.labelMedium)
            ?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w600,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: highContrast
            ? colors.surface
            : AppStatusColors.background(colors, tone),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(
          width: highContrast ? 2 : 1,
          color: highContrast
              ? colors.onSurface
              : AppStatusColors.border(colors, tone),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? AppSpacing.xs : 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              ExcludeSemantics(
                child: Icon(
                  icon,
                  size: compact ? 14 : 16,
                  color: foreground,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                style: textStyle,
                softWrap: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
