import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:top_coffee_pos/core/routing/app_shell.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';

void main() {
  testWidgets('POS stays highlighted when cart and checkout are pushed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(selectedRoute: state.uri.path, child: child),
          routes: [
            for (final path in ['/home', '/pos', '/pos/checkout'])
              GoRoute(
                path: path,
                builder: (context, state) =>
                    Scaffold(body: Text('Screen: $path')),
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
          child: MaterialApp.router(
              theme: CoffeeStudioTheme.light, routerConfig: router)),
    );
    await tester.pumpAndSettle();

    bool selected(String label) {
      final labelFinder = find.text(label);
      expect(labelFinder, findsOneWidget);

      final selectedIcon =
          label == 'POS' ? Icons.point_of_sale : Icons.dashboard;
      final unselectedIcon = label == 'POS'
          ? Icons.point_of_sale_outlined
          : Icons.dashboard_outlined;

      final active = find.byIcon(selectedIcon);
      final inactive = find.byIcon(unselectedIcon);

      expect(active.evaluate().length + inactive.evaluate().length, 1);
      return active.evaluate().isNotEmpty;
    }

    expect(selected('Dashboard'), isTrue);
    expect(selected('POS'), isFalse);

    unawaited(router.push<void>('/pos'));
    await tester.pumpAndSettle();
    expect(selected('POS'), isTrue);
    expect(selected('Dashboard'), isFalse);
    unawaited(router.push<void>('/pos/checkout'));
    await tester.pumpAndSettle();
    expect(selected('POS'), isTrue);
    expect(selected('Dashboard'), isFalse);
    router.pop();
    await tester.pumpAndSettle();
    expect(selected('POS'), isTrue);
    router.pop();
    await tester.pumpAndSettle();

    expect(selected('Dashboard'), isTrue);
    expect(selected('POS'), isFalse);
    expect(tester.takeException(), isNull);
  });
}
