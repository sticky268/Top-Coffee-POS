import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/checkout_actions.dart';

void main() {
  testWidgets('QR prompt remains cancellable on a short phone at 200% text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var submissions = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: Scaffold(
          body: SingleChildScrollView(
              child: CheckoutActions(
        totalLabel: r'$12.00',
        qrCents: 1200,
        enabled: true,
        inline: true,
        isSubmitting: false,
        onComplete: (_) => submissions++,
      ))),
    ));
    await tester.ensureVisible(find.text('Complete Sale'));
    await tester.tap(find.text('Complete Sale'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm QR payment'), findsOneWidget);
    await tester.ensureVisible(find.text('Go back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(submissions, 0);
    expect(tester.takeException(), isNull);
  });

  for (final printReceipt in [false, true]) {
    testWidgets(
        'QR requires a fresh confirmation before completion, print=$printReceipt',
        (tester) async {
      final calls = <bool>[];
      Widget checkout(int cents) => MaterialApp(
              home: Scaffold(
                  body: CheckoutActions(
            totalLabel: r'$5.00',
            qrCents: cents,
            enabled: true,
            isSubmitting: false,
            onComplete: calls.add,
            inline: true,
          )));
      await tester.pumpWidget(checkout(125));
      final button =
          find.text(printReceipt ? 'Complete & Print' : 'Complete Sale');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.textContaining(r'Check the merchant account for $1.25'),
          findsOneWidget);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.pumpWidget(checkout(150));
      await tester.tap(find.textContaining(r'Received $1.25'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(r'Received $1.50'));
      await tester.pumpAndSettle();
      expect(calls, [printReceipt]);
    });
  }

  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(360, 320)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('checkout actions fit $size at text scale $scale',
          (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
          data:
              MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Scaffold(
              body: Column(children: [
            const Expanded(
                child: SingleChildScrollView(child: SizedBox(height: 1800))),
            CheckoutActions(
                totalLabel: '\$125.25',
                enabled: true,
                isSubmitting: false,
                onComplete: (_) {}),
          ])),
        )));
        expect(find.text('Total due'), findsOneWidget);
        expect(find.text('Complete & Print'), findsOneWidget);
        expect(find.text('Complete Sale'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('tablet payment buttons stack vertically', (tester) async {
    await tester.binding.setSurfaceSize(const Size(860, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Align(
      alignment: Alignment.bottomCenter,
      child: CheckoutActions(
          totalLabel: '\$5.00',
          secondaryTotalLabel: '20,000៛',
          enabled: true,
          isSubmitting: false,
          onComplete: (_) {}),
    ))));

    final print =
        tester.getRect(find.widgetWithText(FilledButton, 'Complete & Print'));
    final sale =
        tester.getRect(find.widgetWithText(OutlinedButton, 'Complete Sale'));
    expect(print.bottom, lessThan(sale.top));
    expect(print.left, sale.left);
    expect(print.width, sale.width);
    expect(print.height, sale.height);
    expect(tester.getRect(find.text('Total due')).bottom, lessThan(print.top));
    expect(find.text('20,000៛'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'inline total scrolls with the order instead of following the screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(860, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      const SizedBox(height: 900, child: Text('Order details')),
      CheckoutActions(
          inline: true,
          totalLabel: '\$5.00',
          enabled: true,
          isSubmitting: false,
          onComplete: (_) {}),
    ]))));
    expect(find.text('Total due').hitTestable(), findsNothing);
    await tester.scrollUntilVisible(find.text('Complete Sale'), 300,
        scrollable: find.byType(Scrollable));
    await tester.pumpAndSettle();
    expect(find.text('Total due').hitTestable(), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('Total due').hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'actions preserve chosen receipt behavior and block while submitting',
      (tester) async {
    final choices = <bool>[];
    Future<void> show(bool busy) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Align(
                  alignment: Alignment.bottomCenter,
                  child: CheckoutActions(
                      totalLabel: '\$5.00',
                      enabled: true,
                      isSubmitting: busy,
                      onComplete: choices.add))),
        ));
    await show(false);
    await tester.tap(find.text('Complete & Print'));
    await tester.tap(find.text('Complete Sale'));
    expect(choices, [true, false]);
    await show(true);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull);
  });
}
