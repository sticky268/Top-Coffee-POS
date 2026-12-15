import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/discount_offer_card.dart';

void main() {
  for (final percent in [true, false]) {
    testWidgets('offer card displays value and forwards selection: $percent',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: DiscountOfferCard(
        offer: {
          'name': 'Staff offer',
          'value': '20.00',
          'type': percent ? 'percent' : 'fixed',
          'requires_manager': true
        },
        selected: true,
        onTap: () => taps++,
      ))));
      expect(find.text(percent ? '20% off' : '\$20.00 off'), findsOneWidget);
      expect(find.text('Manager approval required'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      await tester.tap(find.text('Staff offer'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
