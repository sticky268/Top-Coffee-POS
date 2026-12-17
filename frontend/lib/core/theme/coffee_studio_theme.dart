import 'package:flutter/material.dart';
import 'app_colors.dart';

import 'app_surfaces.dart';
import 'app_theme.dart';

/// Permanent Top Coffee POS theme built on shared component styles.
abstract final class CoffeeStudioTheme {
  // A consistent cafe palette across shortcuts, menu hubs and statistics.
  static const _accents = [
    Color(0xFF087F70),
    Color(0xFFC74F35),
    Color(0xFF7350A2),
    Color(0xFF2468A0),
    Color(0xFF996000),
  ];

  static Color accentInk(BuildContext context, int index) {
    final color = _accents[index.abs() % _accents.length];
    return Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(color, Colors.white, .55)!
        : color;
  }

  static Color accentSurface(
          BuildContext context, int index) =>
      Color.alphaBlend(
          _accents[index.abs() % _accents.length].withValues(
              alpha:
                  Theme.of(context).brightness == Brightness.dark ? .25 : .16),
          Theme.of(context).colorScheme.surface);

  static const saleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF214E3B), Color(0xFF356B4B)],
  );

  static ThemeData get light => _build(false);
  static ThemeData get dark => _build(true);

  static ThemeData _build(bool dark) {
    final base = dark ? AppTheme.dark : AppTheme.light;
    final scheme = base.colorScheme.copyWith(
      primary: dark ? const Color(0xFFA9D5B8) : const Color(0xFF214E3B),
      onPrimary: dark ? const Color(0xFF152D20) : Colors.white,
      primaryContainer:
          dark ? const Color(0xFF304D3B) : const Color(0xFFE1EDE3),
      onPrimaryContainer:
          dark ? const Color(0xFFD6EBDD) : const Color(0xFF214E3B),
      secondaryContainer:
          dark ? const Color(0xFF503A2B) : const Color(0xFFF4E5CD),
      tertiary: dark ? const Color(0xFFD0B6D2) : const Color(0xFF775C7A),
    );
    final foundation = AppTheme.build(
      dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
    );
    final header = foundation.appBarTheme.copyWith(
      backgroundColor: AppColors.espresso,
      foregroundColor: AppColors.white,
      titleTextStyle: foundation.textTheme.titleLarge
          ?.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
      iconTheme: const IconThemeData(color: AppColors.white),
      actionsIconTheme: const IconThemeData(color: AppColors.white),
    );
    return foundation.copyWith(
      colorScheme: scheme,
      appBarTheme: header,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF151C18) : const Color(0xFFF7F5EF),
      cardTheme: AppSurfaces.cardTheme(scheme),
      filledButtonTheme: FilledButtonThemeData(
        style: foundation.filledButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? scheme.onSurface.withValues(alpha: .12)
                  : scheme.primary),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? scheme.onSurface.withValues(alpha: .38)
                  : scheme.onPrimary),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      chipTheme: foundation.chipTheme.copyWith(
        selectedColor: scheme.primaryContainer,
      ),
      listTileTheme: foundation.listTileTheme.copyWith(
        selectedTileColor: scheme.primaryContainer,
        selectedColor: scheme.onPrimaryContainer,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(scheme.surfaceContainerLow),
        dividerThickness: 1,
        headingTextStyle: foundation.textTheme.labelLarge,
        dataTextStyle: foundation.textTheme.bodyMedium,
      ),
    );
  }

  /// A local palette for navigation only, independent of the content's mode.
  static ThemeData navigation(ThemeData content) => content.copyWith(
        colorScheme: content.colorScheme.copyWith(
          surface: AppColors.espresso,
          onSurface: AppColors.white,
          onSurfaceVariant: const Color(0xFFDEDFD5),
          primary: AppColors.caramel,
          onPrimary: AppColors.espresso,
          primaryContainer: const Color(0xFF356B4B),
          onPrimaryContainer: AppColors.white,
          outlineVariant: const Color(0xFF61483E),
        ),
        textTheme: content.textTheme
            .apply(bodyColor: AppColors.white, displayColor: AppColors.white),
      );
}
