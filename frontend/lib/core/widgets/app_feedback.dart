import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_status_badge.dart';

/// Keep the messenger queue, swipe dismissal and existing action callbacks.
SnackBar appFeedback(
  BuildContext context, {
  required Widget content,
  AppStatusTone tone = AppStatusTone.error,
  SnackBarAction? action,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final highContrast = MediaQuery.highContrastOf(context);
  final ink = AppStatusColors.foreground(colors, tone);
  final icon = switch (tone) {
    AppStatusTone.error => Icons.error_outline_rounded,
    AppStatusTone.warning => Icons.warning_amber_rounded,
    AppStatusTone.success => Icons.check_circle_outline_rounded,
    _ => Icons.info_outline_rounded,
  };
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    elevation: 4,
    duration: const Duration(seconds: 6),
    showCloseIcon: action == null,
    closeIconColor: colors.onSurface,
    backgroundColor: AppStatusColors.background(colors, tone),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.panel),
      side: BorderSide(
          width: highContrast ? 2 : 1,
          color: highContrast
              ? colors.onSurface
              : AppStatusColors.border(colors, tone)),
    ),
    action: action,
    content: Row(
      children: [
        ExcludeSemantics(child: Icon(icon, color: ink, size: AppSizes.icon)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
            child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .3),
          child: SingleChildScrollView(
            primary: false,
            child: DefaultTextStyle(
              style: theme.textTheme.bodyMedium!.copyWith(
                  color: colors.onSurface, fontWeight: FontWeight.w600),
              child: content,
            ),
          ),
        )),
      ],
    ),
  );
}
