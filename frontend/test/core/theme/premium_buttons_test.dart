import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';
import 'package:top_coffee_pos/core/widgets/app_buttons.dart' as pos_ui;

void main() {
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    final theme = dark ? CoffeeStudioTheme.dark : CoffeeStudioTheme.light;
    final scheme = theme.colorScheme;

    Future<void> show(
      WidgetTester tester,
      Widget control,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(child: control),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('$mode primary button uses brand colors', (tester) async {
      await show(
        tester,
        pos_ui.PrimaryButton(
          onPressed: () {},
          child: const Text('Save'),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );

      expect(
        button.style!.backgroundColor!.resolve({}),
        scheme.primary,
      );
      expect(
        button.style!.foregroundColor!.resolve({}),
        scheme.onPrimary,
      );
    });

    testWidgets('$mode secondary button has transparent surface',
        (tester) async {
      await show(
        tester,
        pos_ui.SecondaryButton(
          onPressed: () {},
          child: const Text('Cancel'),
        ),
      );

      final button = tester.widget<TextButton>(
        find.byType(TextButton),
      );

      expect(
        button.style!.backgroundColor!.resolve({}),
        Colors.transparent,
      );
      expect(
        button.style!.foregroundColor!.resolve({}),
        scheme.primary,
      );
    });

    testWidgets('$mode outlined button uses neutral surface', (tester) async {
      await show(
        tester,
        pos_ui.OutlinedButton(
          onPressed: () {},
          child: const Text('History'),
        ),
      );

      final button = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );

      expect(
        button.style!.backgroundColor!.resolve({}),
        scheme.surface,
      );
      expect(
        button.style!.foregroundColor!.resolve({}),
        scheme.onSurface,
      );
      expect(
        button.style!.side!.resolve({})!.color,
        scheme.outline,
      );
    });

    testWidgets('$mode POS action retains premium size', (tester) async {
      await show(
        tester,
        pos_ui.PosActionButton(
          onPressed: () {},
          child: const Text('Complete Sale'),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );

      expect(
        button.style!.minimumSize!.resolve({})!.height,
        AppSizes.posActionHeight,
      );
      expect(
        button.style!.textStyle!.resolve({})!.fontSize,
        16,
      );
      expect(
        button.style!.backgroundColor!.resolve({}),
        scheme.primary,
      );
    });

    testWidgets('$mode danger button retains semantic colors', (tester) async {
      await show(
        tester,
        pos_ui.DangerButton(
          onPressed: () {},
          child: const Text('Delete'),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );

      expect(
        button.style!.backgroundColor!.resolve({}),
        scheme.error,
      );
      expect(
        button.style!.foregroundColor!.resolve({}),
        scheme.onError,
      );
    });

    testWidgets('$mode disabled button uses muted colors', (tester) async {
      await show(
        tester,
        const pos_ui.PrimaryButton(
          onPressed: null,
          child: Text('Save'),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );

      expect(button.onPressed, isNull);
      expect(
        button.style!.backgroundColor!.resolve({
          WidgetState.disabled,
        }),
        scheme.onSurface.withValues(alpha: 0.12),
      );
      expect(
        button.style!.foregroundColor!.resolve({
          WidgetState.disabled,
        }),
        scheme.onSurface.withValues(alpha: 0.38),
      );
    });

    testWidgets('$mode intentional color overrides are preserved',
        (tester) async {
      await show(
        tester,
        pos_ui.PrimaryButton(
          onPressed: () {},
          style: FilledButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
          ),
          child: const Text('Custom'),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );

      expect(
        button.style!.backgroundColor!.resolve({}),
        Colors.indigo,
      );
      expect(
        button.style!.foregroundColor!.resolve({}),
        Colors.white,
      );
    });
  }
}
