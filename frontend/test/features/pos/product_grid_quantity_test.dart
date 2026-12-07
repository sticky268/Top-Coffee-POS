import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/domain/pos_models.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/product_grid.dart';

void main() {
  testWidgets('product grid uses quantities supplied by the held order',
      (tester) async {
    final product = PosProduct(
      id: 7,
      name: 'Cappuccino',
      sku: 'CAP-01',
      description: null,
      category: null,
      price: 3.50,
      variants: const [],
    );

    await tester.view.setPhysicalSize(const Size(480, 800));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ProductGrid(
              products: [product],
              crossAxisCount: 2,
              quantityByProduct: const {7: 3},
              onProductSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 in cart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
