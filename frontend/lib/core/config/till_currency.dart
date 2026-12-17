/// Shop-approved display/shortcut rate; payment accounting remains in USD.
/// Changing this rate never rewrites historical orders or rounds change.
class TillCurrency {
  /// Payment columns store DECIMAL(12, 2). Never round a cashier's input.
  static int? usdCents(String input) {
    final raw = input.trim();
    if (!RegExp(r'^(?:[0-9]+(?:\.[0-9]{0,2})?|\.[0-9]{1,2})$').hasMatch(raw)) {
      return null;
    }
    final parts = raw.split('.');
    final fraction = parts.length == 2 ? parts.last : '';
    final cents = int.tryParse('${parts.first}${fraction.padRight(2, '0')}');
    return cents != null && cents <= 999999999999 ? cents : null;
  }

  static const int rielPerDollar =
      int.fromEnvironment('KHR_PER_USD', defaultValue: 4000);

  static int rielForUsd(double usd) {
    if (!usd.isFinite || usd < 0 || rielPerDollar <= 0) {
      throw ArgumentError(
          'A finite nonnegative amount and positive shop rate are required.');
    }
    return ((usd * 100).round() * rielPerDollar ~/ 100);
  }

  /// Only banknotes exactly representable in USD cents are offered.
  static List<int> rielQuickAmounts(double totalUsd) {
    if (rielPerDollar <= 0 || !totalUsd.isFinite || totalUsd < 0) {
      return const [];
    }
    final cents = (totalUsd * 100).round();
    const notes = [1000, 2000, 5000, 10000, 20000, 50000, 100000];
    return notes
        .where((note) =>
            note * 100 % rielPerDollar == 0 &&
            note * 100 ~/ rielPerDollar >= cents)
        .take(4)
        .toList();
  }

  static double usdForRielNote(int riel) {
    if (rielPerDollar <= 0 || riel < 0 || riel * 100 % rielPerDollar != 0) {
      throw ArgumentError(
          'This riel amount cannot be represented exactly in USD cents.');
    }
    return (riel * 100 ~/ rielPerDollar) / 100;
  }
}
