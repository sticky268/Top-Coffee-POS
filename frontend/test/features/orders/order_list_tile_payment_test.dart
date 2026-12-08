import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/orders/domain/order_models.dart';
import 'package:top_coffee_pos/features/orders/presentation/widgets/order_list_tile.dart';

void main() {
  testWidgets('order history tile shows all split payment methods without opening order',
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

    await tester.view.setPhysicalSize(const Size(390, 800));
    await tester.view.setDevicePixelRatio(1);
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
    expect(tester.takeException(), isNull);
  });
}
