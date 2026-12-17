import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_inputs.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static const fontFallback = AppTypography.fontFallback;
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData build(Brightness brightness, {ColorScheme? colorScheme}) =>
      _build(brightness, colorScheme: colorScheme);

  static ThemeData _build(Brightness brightness, {ColorScheme? colorScheme}) {
    final isDark = brightness == Brightness.dark;
    final scheme = colorScheme ??
        ColorScheme.fromSeed(
          seedColor: AppColors.espresso,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? AppColors.caramel : AppColors.espresso,
          onPrimary: isDark ? AppColors.espresso : AppColors.white,
          primaryContainer: isDark
              ? AppColors.darkCoffeeContainer
              : AppColors.coffeeContainer,
          onPrimaryContainer: isDark ? AppColors.darkText : AppColors.espresso,
          secondary: AppColors.caramel,
          onSecondary: AppColors.espresso,
          secondaryContainer: isDark
              ? AppColors.darkCoffeeContainer
              : AppColors.coffeeContainer,
          onSecondaryContainer:
              isDark ? AppColors.darkText : AppColors.espresso,
          tertiary: isDark ? AppColors.darkReady : AppColors.ready,
          onTertiary: isDark ? AppColors.night : AppColors.white,
          surface: isDark ? AppColors.darkSurface : AppColors.white,
          surfaceContainerLowest: isDark ? AppColors.night : AppColors.white,
          surfaceContainerLow: isDark ? AppColors.darkSurface : AppColors.cream,
          surfaceContainer:
              isDark ? AppColors.darkRaised : AppColors.softSurface,
          surfaceContainerHigh:
              isDark ? AppColors.darkRaised : AppColors.softSurface,
          surfaceContainerHighest:
              isDark ? AppColors.darkBorder : AppColors.border,
          onSurface: isDark ? AppColors.darkText : AppColors.ink,
          onSurfaceVariant: isDark ? AppColors.darkMuted : AppColors.muted,
          outline: isDark ? AppColors.darkMuted : AppColors.muted,
          outlineVariant: isDark ? AppColors.darkBorder : AppColors.border,
          error: isDark ? AppColors.darkError : AppColors.error,
          onError: isDark ? AppColors.night : AppColors.white,
          errorContainer: isDark ? AppColors.darkRaised : AppColors.softSurface,
          onErrorContainer: isDark ? AppColors.darkError : AppColors.error,
          shadow: AppColors.shadow,
          scrim: AppColors.receiptInk,
        );
    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
    );
    const buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
          Size(AppSizes.touchTarget, AppSizes.touchTarget)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
            horizontal: AppSpacing.xl, vertical: AppSpacing.md),
      ),
      shape: WidgetStatePropertyAll(controlShape),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: fontFallback,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      animationDuration: Duration(milliseconds: 180),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: isDark ? AppColors.night : AppColors.cream,
      visualDensity: VisualDensity.standard,
    );
    final typography = AppTypography.build(base.textTheme);

    return base.copyWith(
      textTheme: typography,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.night : AppColors.cream,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: AppColors.transparent,
        shadowColor: AppColors.shadow.withValues(alpha: isDark ? 0.18 : 0.08),
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: buttonStyle.copyWith(
          elevation: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? 0 : 2,
          ),
          shadowColor: WidgetStatePropertyAll(
            AppColors.shadow.withValues(alpha: 0.18),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStatePropertyAll(scheme.primary),
          foregroundColor: WidgetStatePropertyAll(scheme.onPrimary),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: buttonStyle.copyWith(
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      textButtonTheme: const TextButtonThemeData(style: buttonStyle),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
              Size(AppSizes.touchTarget, AppSizes.touchTarget)),
          shape: const WidgetStatePropertyAll(controlShape),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? scheme.onSurface.withValues(alpha: 0.38)
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      inputDecorationTheme: AppInputs.build(scheme),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small)),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: fontFallback,
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        height: AppSizes.navigationHeight,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            color: scheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: AppSpacing.md,
        shape: controlShape,
        selectedTileColor: scheme.primaryContainer,
        selectedColor: scheme.onPrimaryContainer,
        iconColor: scheme.onSurfaceVariant,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: AppColors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.dialog)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.06);
            }
            return states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.38);
            }
            return states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface;
          }),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
                horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: controlShape,
      ),
    );
  }
}
