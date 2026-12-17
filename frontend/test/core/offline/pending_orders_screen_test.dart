import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/offline/hold_summary.dart';
import 'package:top_coffee_pos/features/pos/domain/pos_models.dart';
import 'package:top_coffee_pos/core/offline/order_outbox.dart';
import 'package:top_coffee_pos/core/offline/order_sync.dart';
import 'package:top_coffee_pos/core/offline/pending_orders_screen.dart';

void main() {
  testWidgets('unconfirmed holds warn only about the same table',
      (tester) async {
    PendingOrder hold(String uuid, int table) => PendingOrder(
          uuid: uuid,
          userId: 1,
          branchId: 2,
          endpoint: '/orders/hold',
          payload: {
            'table_id': table,
            'items': [
              {'product_id': 42, 'quantity': 2}
            ],
          },
          createdAt: DateTime.utc(2026, 10, 8),
          fingerprint: uuid,
          status: 'review',
        );
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const scope = (userId: 1, branchId: 2);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        orderScopeProvider.overrideWithValue(scope),
        holdProductsProvider(scope).overrideWith((ref) async => const {
              42: PosProduct(
                  id: 42,
                  name: 'Latte',
                  sku: null,
                  description: null,
                  category: null,
                  price: 3,
                  variants: []),
            }),
        holdTablesProvider(scope).overrideWith((ref) async => {1: 'T1'}),
        pendingOrdersProvider.overrideWith(
            (ref) => Stream.value([hold('a', 1), hold('b', 1), hold('c', 2)]))
      ],
      child: const MaterialApp(home: PendingOrdersScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Another hold'), findsNWidgets(2));
    expect(find.text('2 × Latte'), findsNWidgets(3));
    expect(find.text('Hold request · T1'), findsNWidgets(2));
    expect(find.text('Hold request · Table ID 2'), findsOneWidget);
    expect(find.text('Retry original request'), findsNWidgets(3));
    await tester.tap(find.text('Retry original request').first);
    await tester.pumpAndSettle();
    expect(find.text('Retry this hold?'), findsOneWidget);
    await tester.tap(find.text('Keep pending'));
    await tester.pumpAndSettle();
    expect(find.text('Retry this hold?'), findsNothing);
    expect(find.text('Retry original request'), findsNWidgets(3));
  });

  for (final status in ['pending', 'synced']) {
    testWidgets(
        '$status order fits a small screen and only confirmed sales expose receipts',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final order = PendingOrder(
        uuid: '550e8400-e29b-41d4-a716-446655440000',
        userId: 1,
        branchId: 2,
        endpoint: '/orders',
        payload: {'expected_total': 3.5},
        createdAt: DateTime.utc(2026, 10, 8),
        fingerprint: 'fixture',
        status: status,
        orderId: status == 'synced' ? 42 : null,
      );
      await tester.pumpWidget(ProviderScope(
        overrides: [
          pendingOrdersProvider.overrideWith((ref) => Stream.value([order]))
        ],
        child: const MaterialApp(home: PendingOrdersScreen()),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final statusLabel = find.text(
        status == 'synced' ? 'Confirmed by server' : 'Waiting for connection',
      );
      // The new status summary precedes the lazily built order cards.
      // Reach the actual card before asserting its status and receipt actions.
      await tester.scrollUntilVisible(
        statusLabel,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(statusLabel, findsOneWidget);
      if (status == 'synced') {
        await tester.scrollUntilVisible(
          find.text('Print Receipt'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Print Receipt').hitTestable(), findsOneWidget);
      }
      expect(find.text('Payment completed'), findsNothing);
      expect(find.text('Print Receipt'),
          status == 'synced' ? findsOneWidget : findsNothing);
      expect(find.text('E-Receipt'),
          status == 'synced' ? findsOneWidget : findsNothing);
      expect(
          find.text(status == 'synced'
              ? 'Confirmed by server'
              : 'Waiting for connection'),
          findsOneWidget);
    });
  }
}
