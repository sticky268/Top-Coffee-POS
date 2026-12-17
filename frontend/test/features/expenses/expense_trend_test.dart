import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/features/expenses/domain/expense_models.dart';
import 'package:top_coffee_pos/features/expenses/presentation/expenses_screen.dart';

void main() {
  testWidgets('weekly expense labels retain cents at phone width', (tester) async {
    const amounts = [0, 0.01, 0.49, 0, 0, 8, 1.25];
    const days = ['Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed'];
    final summary = ExpenseSummary.fromJson({
      'today': 1.25,
      'week': 9.25,
      'previous_week': 0.5,
      'month': 9.75,
      'previous_month': 0,
      'trend': [
        for (var i = 0; i < amounts.length; i++)
          {'date': '2026-12-${10 + i}', 'day': days[i], 'amount': amounts[i]},
      ],
    });
    expect(summary.trend.last.amount, summary.today);
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: SizedBox(width: 320, child: ExpenseTrendChart(summary: summary)),
          ),
        ),
      ));
      expect(find.text(r'$0.00'), findsNWidgets(3));
      expect(find.text(r'$0.01'), findsOneWidget);
      expect(find.text(r'$0.49'), findsOneWidget);
      expect(find.text(r'$8.00'), findsOneWidget);
      expect(find.text(r'$1.25'), findsOneWidget);
      expect(find.byTooltip(r'Wed $1.25'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
