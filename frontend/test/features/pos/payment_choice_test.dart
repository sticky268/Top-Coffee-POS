import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/checkout_summary.dart';

void main() {
  for (final theme in [CoffeeStudioTheme.light, CoffeeStudioTheme.dark]) {
    for (final lang in ['en', 'km']) {
      testWidgets(
          'payment method accessibility ${theme.brightness} $lang at double text size',
          (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('km')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CheckoutChoiceSelector(
                    choices: ['cash', 'card', 'qr', 'split']
                        .map(CheckoutChoice.payment)
                        .toList(),
                    selected: 'split',
                    onChanged: (_) {},
                  ))),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(lang == 'km' ? 'បែងចែក' : 'Split'),
            findsOneWidget);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  }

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
