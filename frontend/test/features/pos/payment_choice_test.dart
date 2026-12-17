import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/checkout_summary.dart';

void main() {
  testWidgets(
      'payment choices preserve codes, wrap on narrow screens and respect submit lock',
      (tester) async {
    String? picked;
    Future<void> display(bool enabled) => tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 220,
                child: CheckoutChoiceSelector(
                  choices: ['cash', 'card', 'qr', 'split']
                      .map(CheckoutChoice.payment)
                      .toList(),
                  selected: 'cash',
                  enabled: enabled,
                  onChanged: (value) => picked = value,
                )))));
    await display(true);
    for (final label in ['Cash', 'Card', 'QR', 'Split']) {
      await tester.tap(find.text(label));
      expect(picked, label.toLowerCase());
    }
    await display(false);
    await tester.tap(find.text('Cash'));
    expect(picked, 'split');
    expect(tester.takeException(), isNull);
  });
}
