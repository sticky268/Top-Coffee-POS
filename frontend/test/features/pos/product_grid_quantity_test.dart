import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/domain/pos_models.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/product_grid.dart';

void main() {
  testWidgets('product grid uses quantities supplied by the held order',
      (tester) async {
    const product = PosProduct(
      id: 7,
      name: 'Cappuccino',
      sku: 'CAP-01',
      description: null,
      category: null,
      price: 3.50,
      variants: const [],
    );

    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1;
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
              quantityBadgeLabel: 'in order',
              onProductSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 in order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
