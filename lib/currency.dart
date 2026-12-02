// Currencies for the Price field (Rule C) and the conversion between them.
//
// The rates are live: at start-up the app downloads today's rates
// (lib/services/rates_service.dart) and keeps the last ones on the phone.
// Offline on the very first launch it uses these built-in rates:
//   1 USD = 89,500 LBP  (official Banque du Liban rate since 2024)
//   1 USD = 0.92 EUR
// Pure Dart, tested in test/currency_test.dart.

class Currency {
  final String code; // e.g. "USD"
  final String name; // shown in the drop-down
  final double perUsd; // built-in rate: how many of this currency 1 USD buys
  final int decimals; // LBP has no cents

  const Currency(this.code, this.name, this.perUsd, this.decimals);
}

const usd = Currency('USD', 'US dollar', 1, 2);
const lbp = Currency('LBP', 'Lebanese pound', 89500, 0);
const eur = Currency('EUR', 'Euro', 0.92, 2);

/// USD is the default, as in Rule C ("3.50 USD").
const currencies = [usd, lbp, eur];
const defaultCurrency = 'USD';

/// Finds a currency by its code. Unknown codes fall back to USD.
Currency currencyOf(String code) =>
    currencies.firstWhere((c) => c.code == code, orElse: () => usd);

/// The rates in use. They start as the built-in ones and are replaced by
/// downloaded (or saved) rates with [update].
class ExchangeRates {
  final Map<String, double> _perUsd = {
    for (final c in currencies) c.code: c.perUsd,
  };

  /// When the rates were published; null = built-in rates.
  DateTime? updated;

  double perUsd(String code) => _perUsd[code] ?? currencyOf(code).perUsd;

  /// Takes the new rates for the currencies the app knows. Missing or
  /// invalid values keep the old rate.
  void update(Map<String, double> perUsd, DateTime when) {
    for (final c in currencies) {
      final rate = perUsd[c.code];
      if (rate != null && rate > 0 && rate.isFinite) _perUsd[c.code] = rate;
    }
    _perUsd[defaultCurrency] = 1;
    updated = when;
  }

  /// Back to the built-in rates (used by tests).
  void reset() {
    for (final c in currencies) {
      _perUsd[c.code] = c.perUsd;
    }
    updated = null;
  }
}

final exchangeRates = ExchangeRates();

/// Rounds [amount] to the number of decimals the currency uses.
double roundTo(double amount, String code) {
  final d = currencyOf(code).decimals;
  return double.parse(amount.toStringAsFixed(d));
}

/// Converts [amount] from one currency to another, going through USD,
/// rounded for the target currency. Example: 1 USD -> 89500 LBP.
double convert(double amount, String from, String to) {
  if (from == to) return amount;
  final inUsd = amount / exchangeRates.perUsd(from);
  return roundTo(inUsd * exchangeRates.perUsd(to), to);
}

/// Amount as typed in the price field: "3.50" (USD/EUR), "89500" (LBP).
String amountText(double amount, String code) =>
    amount.toStringAsFixed(currencyOf(code).decimals);
