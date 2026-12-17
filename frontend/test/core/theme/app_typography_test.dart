import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/app_typography.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';

void main() {
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    final theme = dark ? CoffeeStudioTheme.dark : CoffeeStudioTheme.light;

    test('$mode typography uses consistent font families', () {
      final text = theme.textTheme;

      final styles = [
        text.displayLarge,
        text.displayMedium,
        text.displaySmall,
        text.headlineLarge,
        text.headlineMedium,
        text.headlineSmall,
        text.titleLarge,
        text.titleMedium,
        text.titleSmall,
        text.bodyLarge,
        text.bodyMedium,
        text.bodySmall,
        text.labelLarge,
        text.labelMedium,
        text.labelSmall,
      ];

      for (final style in styles) {
        expect(style, isNotNull);
        expect(style!.fontFamily, AppTypography.fontFamily);
        expect(
          style.fontFamilyFallback,
          contains('TopCoffeeReceiptKhmer'),
        );
        expect(style.letterSpacing, 0);
      }
    });

    test('$mode typography preserves visual hierarchy', () {
      final text = theme.textTheme;

      expect(text.displayLarge!.fontSize, 40);
      expect(text.displayMedium!.fontSize, 36);
      expect(text.displaySmall!.fontSize, 32);
      expect(text.headlineLarge!.fontSize, 28);
      expect(text.headlineMedium!.fontSize, 24);
      expect(text.headlineSmall!.fontSize, 20);
      expect(text.titleLarge!.fontSize, 22);
      expect(text.titleMedium!.fontSize, 16);
      expect(text.titleSmall!.fontSize, 14);
      expect(text.bodyLarge!.fontSize, 16);
      expect(text.bodyMedium!.fontSize, 14);
      expect(text.bodySmall!.fontSize, 12);
      expect(text.labelLarge!.fontSize, 14);
      expect(text.labelMedium!.fontSize, 12);
      expect(text.labelSmall!.fontSize, 11);
    });

    test('$mode financial typography uses tabular figures', () {
      final text = theme.textTheme;

      for (final style in [
        text.displayLarge,
        text.displayMedium,
        text.displaySmall,
      ]) {
        expect(
          style!.fontFeatures!.any(
            (feature) => feature.feature == 'tnum',
          ),
          isTrue,
        );
      }
    });

    test('$mode app bar uses shared title typography', () {
      expect(
        theme.appBarTheme.titleTextStyle!.fontSize,
        theme.textTheme.titleLarge!.fontSize,
      );

      expect(
        theme.appBarTheme.titleTextStyle!.fontWeight,
        FontWeight.w700,
      );
    });

    testWidgets('$mode text respects system text scaling', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              body: Text('Top Coffee POS'),
            ),
          ),
        ),
      );

      final context = tester.element(find.text('Top Coffee POS'));

      expect(
        MediaQuery.textScalerOf(context).scale(14),
        28,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
