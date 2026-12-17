import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/inline_discount_controls.dart';

void main() {
  testWidgets('branch retry, large text and exact custom cents',
      (tester) async {
    var requests = 0;
    double? applied;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        discountOffersProvider(11).overrideWith((ref) async {
          if (++requests == 1) throw Exception('Offline');
          return List.generate(
              12,
              (i) => {
                    'id': i + 1,
                    'name': 'Offer $i',
                    'type': 'percent',
                    'value': 15,
                    'requires_manager': true,
                  });
        }),
      ],
      child: MaterialApp(
          home: Scaffold(
              body: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: SizedBox(
            width: 300,
            height: 400,
            child: SingleChildScrollView(
              child: InlineDiscountControls(
                  branchId: 11,
                  subtotal: 3.5,
                  discountTotal: 0,
                  selectedOffer: null,
                  onChanged: (amount, offer) => applied = amount),
            )),
      ))),
    ));
    expect(requests, 0);
    await tester.tap(find.text('No discount'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.text('Offer 11'), findsOneWidget);
    for (final input in ['0.001', '3.51', 'NaN', '0.29']) {
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), input);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(applied, input == '0.29' ? .29 : null);
      expect(tester.takeException(), isNull);
    }
  });
}
