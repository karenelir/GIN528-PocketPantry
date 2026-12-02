// Currencies for the Price field (Rule C) and the conversion between them.
//
// The rates are fixed in the app (no internet needed), so they are
// approximate:
//   1 USD = 89,500 LBP  (official Banque du Liban rate since 2024)
//   1 USD = 0.86 EUR    (approximate)
// Pure Dart, tested in test/currency_test.dart.

class Currency {
  final String code; // e.g. "USD"
  final String name; // shown in the drop-down
  final double perUsd; // how many of this currency 1 USD buys
  final int decimals; // LBP has no cents

  const Currency(this.code, this.name, this.perUsd, this.decimals);
}

const usd = Currency('USD', 'US dollar', 1, 2);
const lbp = Currency('LBP', 'Lebanese pound', 89500, 0);
const eur = Currency('EUR', 'Euro', 0.86, 2);

/// USD is the default, as in Rule C ("3.50 USD").
const currencies = [usd, lbp, eur];
const defaultCurrency = 'USD';

/// Finds a currency by its code. Unknown codes fall back to USD.
Currency currencyOf(String code) =>
    currencies.firstWhere((c) => c.code == code, orElse: () => usd);

/// Rounds [amount] to the number of decimals the currency uses.
double roundTo(double amount, String code) {
  final d = currencyOf(code).decimals;
  return double.parse(amount.toStringAsFixed(d));
}

/// Converts [amount] from one currency to another, going through USD,
/// rounded for the target currency. Example: 1 USD -> 89500 LBP.
double convert(double amount, String from, String to) {
  if (from == to) return amount;
  final inUsd = amount / currencyOf(from).perUsd;
  return roundTo(inUsd * currencyOf(to).perUsd, to);
}

/// Amount as typed in the price field: "3.50" (USD/EUR), "89500" (LBP).
String amountText(double amount, String code) =>
    amount.toStringAsFixed(currencyOf(code).decimals);
