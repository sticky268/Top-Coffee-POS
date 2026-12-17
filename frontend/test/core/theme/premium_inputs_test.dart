import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/app_inputs.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/product_search_field.dart';

void main() {
  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.dark
        ? CoffeeStudioTheme.dark
        : CoffeeStudioTheme.light;

    final colors = theme.colorScheme;
    final inputs = AppInputs.build(colors);

    group('Premium inputs - ${brightness.name}', () {
      test('input uses neutral filled surface', () {
        expect(inputs.filled, isTrue);
        expect(inputs.fillColor, colors.surface);
      });

      test('input uses shared content spacing', () {
        expect(
          inputs.contentPadding,
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
        );
      });

      test('input uses shared corner radius', () {
        final border = inputs.border! as OutlineInputBorder;

        expect(
          border.borderRadius,
          BorderRadius.circular(AppRadius.control),
        );
      });

      test('enabled input uses neutral outline', () {
        final border = inputs.enabledBorder! as OutlineInputBorder;

        expect(border.borderSide.color, colors.outlineVariant);
        expect(border.borderSide.width, 1);
      });

      test('focused input uses primary emphasis', () {
        final border = inputs.focusedBorder! as OutlineInputBorder;

        expect(border.borderSide.color, colors.primary);
        expect(border.borderSide.width, 1.5);
      });

      test('disabled input uses subdued outline', () {
        final border = inputs.disabledBorder! as OutlineInputBorder;

        expect(
          border.borderSide.color,
          colors.onSurface.withValues(alpha: 0.12),
        );
      });

      test('validation error uses semantic error color', () {
        final border = inputs.errorBorder! as OutlineInputBorder;

        expect(border.borderSide.color, colors.error);
        expect(border.borderSide.width, 1);
      });

      test('focused validation error remains visible', () {
        final border = inputs.focusedErrorBorder! as OutlineInputBorder;

        expect(border.borderSide.color, colors.error);
        expect(border.borderSide.width, 1.5);
      });

      test('hint uses theme-aware secondary text', () {
        expect(inputs.hintStyle?.color, colors.onSurfaceVariant);
      });

      test('Coffee Studio inherits shared input configuration', () {
        final actual = theme.inputDecorationTheme;

        expect(actual.filled, inputs.filled);
        expect(actual.fillColor, inputs.fillColor);
        expect(actual.contentPadding, inputs.contentPadding);
        expect(actual.border, inputs.border);
        expect(actual.enabledBorder, inputs.enabledBorder);
        expect(actual.focusedBorder, inputs.focusedBorder);
        expect(actual.disabledBorder, inputs.disabledBorder);
        expect(actual.errorBorder, inputs.errorBorder);
        expect(actual.focusedErrorBorder, inputs.focusedErrorBorder);
        expect(actual.hintStyle, inputs.hintStyle);
      });

      testWidgets('product search preserves typing and clearing',
          (tester) async {
        final queries = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: ProductSearchField(onChanged: queries.add),
            ),
          ),
        );

        final field = find.byType(TextField);

        expect(field, findsOneWidget);

        await tester.enterText(field, 'Coffee');
        await tester.pump();

        expect(queries.last, 'Coffee');

        final clear = find.byIcon(Icons.close_rounded);

        expect(clear, findsOneWidget);

        await tester.tap(clear);
        await tester.pump();

        expect(queries.last, isEmpty);
        expect(tester.widget<TextField>(field).controller?.text, isEmpty);
        expect(tester.widget<TextField>(field).focusNode?.hasFocus, isTrue);
        expect(tester.takeException(), isNull);
      });

      testWidgets('rounded dropdown preserves selection', (tester) async {
        String? selected = 'Cash';

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: DropdownButtonFormField<String>(
                      initialValue: selected,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppRadius.control),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Cash',
                          child: Text('Cash'),
                        ),
                        DropdownMenuItem(
                          value: 'QR',
                          child: Text('QR'),
                        ),
                        DropdownMenuItem(
                          value: 'Card',
                          child: Text('Card'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => selected = value);
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(
          find.byType(DropdownButtonFormField<String>),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('QR').last);
        await tester.pumpAndSettle();

        expect(selected, 'QR');
        expect(tester.takeException(), isNull);
      });
    });
  }
}
