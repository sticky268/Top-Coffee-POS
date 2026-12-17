import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/config/till_currency.dart';

void main() {
  test(
      'cash inputs must represent whole USD cents within payment storage limits',
      () {
    expect(TillCurrency.usdCents(' .29 '), 29);
    expect(TillCurrency.usdCents('3.5'), 350);
    expect(TillCurrency.usdCents('9999999999.99'), 999999999999);
    for (final invalid in [
      '',
      '.',
      '-1',
      '1e2',
      'NaN',
      '0.009',
      '10000000000'
    ]) {
      expect(TillCurrency.usdCents(invalid), isNull, reason: invalid);
    }
  });

  test(
      'every cent through USD 50 and every offered note reconciles at 4000 KHR',
      () {
    for (var cents = 0; cents <= 5000; cents++) {
      final due = cents / 100;
      expect(TillCurrency.rielForUsd(due), cents * 40);
      for (final note in TillCurrency.rielQuickAmounts(due)) {
        final tendered = TillCurrency.usdForRielNote(note);
        expect(tendered, greaterThanOrEqualTo(due));
        expect(TillCurrency.rielForUsd(tendered - due), note - cents * 40);
      }
    }
  });

  test('shop rate and shortcuts preserve USD cents with no change rounding',
      () {
    expect(TillCurrency.rielPerDollar, 4000);
    expect(TillCurrency.rielForUsd(3.5), 14000);
    expect(TillCurrency.rielForUsd(0.06), 240);
    expect(TillCurrency.rielQuickAmounts(3.5), [20000, 50000, 100000]);
    expect(TillCurrency.usdForRielNote(20000), 5);
    expect(TillCurrency.usdForRielNote(50000), 12.5);
    expect(() => TillCurrency.usdForRielNote(500), throwsArgumentError);
    expect(TillCurrency.rielQuickAmounts(double.nan), isEmpty);
    expect(() => TillCurrency.rielForUsd(double.infinity), throwsArgumentError);
    expect(() => TillCurrency.rielForUsd(-1), throwsArgumentError);
  });
}
