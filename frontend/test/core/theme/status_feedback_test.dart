import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/core/widgets/app_feedback.dart';
import 'package:top_coffee_pos/core/widgets/app_status_badge.dart';
import 'package:top_coffee_pos/features/orders/presentation/widgets/order_badges.dart';

void main() {
  for (final theme in [CoffeeStudioTheme.light, CoffeeStudioTheme.dark]) {
    final colors = theme.colorScheme;
    for (final tone in AppStatusTone.values) {
      test('${theme.brightness} $tone status contrast', () {
        final a = AppStatusColors.foreground(colors, tone).computeLuminance();
        final b = AppStatusColors.background(colors, tone).computeLuminance();
        expect(
            (max(a, b) + .05) / (min(a, b) + .05), greaterThanOrEqualTo(4.5));
      });
    }
    testWidgets(
        '${theme.brightness} labels wrap and feedback is dismissible at 200%',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => SingleChildScrollView(
                          child: Column(children: [
                        for (final s in [
                          'held',
                          'new',
                          'ready',
                          'preparing',
                          'completed',
                          'cancelled',
                          'future_state'
                        ])
                          orderBadge(context, s),
                        const AppStatusBadge(
                            label: 'បានបញ្ចប់ការទូទាត់ប្រាក់',
                            icon: Icons.check),
                        const PaymentIndicators(
                            methods: ['card', 'cash', 'qr']),
                      ]))))));
      expect(find.text('future_state'), findsOneWidget);
      expect(find.text('Card + Cash + QR'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(PaymentIndicators));
      ScaffoldMessenger.of(context).showSnackBar(appFeedback(context,
          content: const Text(
              'Unable to save. Please check the order and try again.')));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
      'split counts records and legacy summaries without duplicating an individual method',
      (tester) async {
    Future<void> show(List<String> methods, [String? fallback]) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body:
                    PaymentIndicators(methods: methods, fallback: fallback))));
    await show(['cash', 'cash'], 'cash');
    expect(find.text('Split'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    await show(['qr'], 'split');
    expect(find.text('Split'), findsOneWidget);
    expect(find.text('QR'), findsOneWidget);
    await show([], 'card');
    expect(find.text('Card'), findsOneWidget);
    expect(find.text('Split'), findsNothing);
    await show([''], 'cash');
    expect(find.text('Cash'), findsOneWidget);
    await show([]);
    expect(find.byType(AppStatusBadge), findsNothing);
  });
}
