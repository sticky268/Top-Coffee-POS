import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/app_surfaces.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.dark
        ? CoffeeStudioTheme.dark
        : CoffeeStudioTheme.light;

    final colors = theme.colorScheme;

    group('Premium surfaces - ${brightness.name}', () {
      test('standard surface uses theme surface color', () {
        expect(
          AppSurfaces.background(colors),
          colors.surface,
        );
      });

      test('selected surface uses primary container', () {
        expect(
          AppSurfaces.background(colors, selected: true),
          colors.primaryContainer,
        );
      });

      test('standard border uses neutral outline', () {
        final border = AppSurfaces.border(colors);

        expect(border.color, colors.outlineVariant);
        expect(border.width, 1);
      });

      test('selected border uses primary emphasis', () {
        final border = AppSurfaces.border(
          colors,
          selected: true,
        );

        expect(border.color, colors.primary);
        expect(border.width, 1.8);
      });

      test('standard card uses shared corner radius', () {
        final shape = AppSurfaces.shape(colors);

        expect(
          shape.borderRadius,
          BorderRadius.circular(AppRadius.card),
        );
        expect(shape.side, AppSurfaces.border(colors));
      });

      test('custom panel radius is preserved', () {
        final shape = AppSurfaces.shape(
          colors,
          radius: AppRadius.panel,
        );

        expect(
          shape.borderRadius,
          BorderRadius.circular(AppRadius.panel),
        );
      });

      test('selected decoration uses matching surface and border', () {
        final decoration = AppSurfaces.decoration(
          colors,
          selected: true,
        );

        expect(decoration.color, colors.primaryContainer);
        expect(
          decoration.border,
          Border.fromBorderSide(
            AppSurfaces.border(colors, selected: true),
          ),
        );
        expect(
          decoration.borderRadius,
          BorderRadius.circular(AppRadius.card),
        );
      });

      test('premium card theme uses flat neutral surfaces', () {
        final card = AppSurfaces.cardTheme(colors);

        expect(card.color, colors.surface);
        expect(card.elevation, 0);
        expect(card.shadowColor, Colors.transparent);
        expect(card.surfaceTintColor, Colors.transparent);
        expect(card.margin, EdgeInsets.zero);
        expect(card.clipBehavior, Clip.antiAlias);
      });

      test('Coffee Studio uses the shared premium card theme', () {
        final expected = AppSurfaces.cardTheme(colors);
        final actual = theme.cardTheme;

        expect(actual.color, expected.color);
        expect(actual.elevation, expected.elevation);
        expect(actual.shape, expected.shape);
        expect(actual.shadowColor, expected.shadowColor);
        expect(actual.surfaceTintColor, expected.surfaceTintColor);
        expect(actual.margin, expected.margin);
        expect(actual.clipBehavior, expected.clipBehavior);
      });
    });
  }
}
