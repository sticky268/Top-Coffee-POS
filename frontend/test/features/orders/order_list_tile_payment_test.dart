import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/core/widgets/app_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/orders/domain/order_models.dart';
import 'package:top_coffee_pos/features/orders/presentation/widgets/order_list_tile.dart';

void main() {
  testWidgets(
      'order history tile shows all split payment methods without opening order',
      (tester) async {
    final order = OrderSummary(
      id: 43,
      orderNumber: 43,
      uuid: 'split-123',
      orderType: 'takeaway',
      status: 'completed',
      subtotal: 10,
      discountTotal: 0,
      total: 10,
      branch: null,
      cashier: null,
      payment: const OrderPaymentSummary(
        method: 'split',
        status: 'completed',
      ),
      payments: const [
        OrderPaymentSummary(method: 'cash', status: 'completed'),
        OrderPaymentSummary(method: 'qr', status: 'completed'),
      ],
      createdAt: DateTime(2026, 8, 31, 9, 15),
    );

    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderListTile(order: order, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Cash + QR'), findsOneWidget);
    expect(find.text('Split'), findsOneWidget);
    for (final theme in [CoffeeStudioTheme.light, CoffeeStudioTheme.dark]) {
      for (final width in [320.0, 1024.0]) {
        tester.view.physicalSize = Size(width, 820);
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          locale: const Locale('km'),
          supportedLocales: const [Locale('km')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  highContrast: true,
                  textScaler: TextScaler.linear(width < 500 ? 2 : 1)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: OrderListTile(order: order, onTap: () {}))),
        ));
        await tester.pumpAndSettle();
        expect(find.text('បានបញ្ចប់'), findsOneWidget);
        expect(find.text('បែងចែក'), findsOneWidget);
        expect(find.text('សាច់ប្រាក់ + QR'), findsOneWidget);
        expect(find.text(r'$10.00'), findsOneWidget);
        final badge = find.descendant(
            of: find.byType(AppStatusBadge).first, matching: find.byType(Text));
        expect(tester.widget<Text>(badge).style!.color,
            theme.colorScheme.onSurface);
        expect(tester.takeException(), isNull);
      }
    }
    expect(tester.takeException(), isNull);
  });
}
