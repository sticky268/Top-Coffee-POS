import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Shared premium surface styles for Coffee Studio.
abstract final class AppSurfaces {
  static Color background(
    ColorScheme colors, {
    bool selected = false,
  }) =>
      selected ? colors.primaryContainer : colors.surface;

  static BorderSide border(
    ColorScheme colors, {
    bool selected = false,
  }) =>
      BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 1.8 : 1,
      );

  static RoundedRectangleBorder shape(
    ColorScheme colors, {
    double radius = AppRadius.card,
    bool selected = false,
  }) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: border(colors, selected: selected),
      );

  static BoxDecoration decoration(
    ColorScheme colors, {
    double radius = AppRadius.card,
    bool selected = false,
  }) =>
      BoxDecoration(
        color: background(colors, selected: selected),
        borderRadius: BorderRadius.circular(radius),
        border: Border.fromBorderSide(
          border(colors, selected: selected),
        ),
      );

  static CardThemeData cardTheme(ColorScheme colors) => CardThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: shape(colors),
        clipBehavior: Clip.antiAlias,
      );
}
