// Form validators. Each returns null when the value is valid, or the error
// message to show next to the field. They are plain functions so they can be
// unit-tested without building any widget.

import 'currency.dart';
import 'rules.dart';

/// Highest price accepted, in USD: a "reasonableness check" (lecture 2,
/// error recovery: "Did you really mean to order 5000?"). Other currencies
/// use the same limit converted (10,000 USD = 895,000,000 LBP).
const double maxPrice = 10000;

String? validateName(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Name is required';
  if (text.length > maxNameLength) {
    return 'Name must be at most $maxNameLength characters';
  }
  return null;
}

/// [isAdding] is true on the Add screen: there the date cannot be in the past.
/// On the Edit screen an item that already expired can keep its date.
String? validateExpiry(
  DateTime? value,
  DateTime today, {
  required bool isAdding,
}) {
  if (value == null) return 'Choose an expiry date';
  if (isAdding && daysLeft(value, today) < 0) {
    return 'Expiry date cannot be in the past';
  }
  return null;
}

/// Cleans the typed price. For USD/EUR "3,5" means 3.5. LBP has no
/// decimals, so there a comma is a thousands separator: "89,500" = 89500.
String _clean(String? value, String code) {
  final text = (value ?? '').trim();
  return currencyOf(code).decimals == 0
      ? text.replaceAll(',', '')
      : text.replaceAll(',', '.');
}

/// Converts the typed text to a number. Accepts "3.5" and "3,5".
double? parsePrice(String? value, [String code = defaultCurrency]) {
  return double.tryParse(_clean(value, code));
}

/// Rule C: price is a number >= 0, with at most 2 decimals (none for LBP).
String? validatePrice(String? value, [String code = defaultCurrency]) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Price is required (use 0 if it was free)';
  final price = parsePrice(text, code);
  if (price == null || price.isNaN || price.isInfinite) {
    return 'Enter a number, e.g. 3.50';
  }
  if (price < 0) return 'Price cannot be negative';
  final max = convert(maxPrice, defaultCurrency, code);
  if (price > max) {
    return 'Price looks too high (max ${formatPrice(max, code)})';
  }
  final decimals = currencyOf(code).decimals;
  final parts = _clean(text, code).split('.');
  if (parts.length == 2 && parts[1].length > decimals) {
    return decimals == 0
        ? '$code has no decimals, e.g. 89500'
        : 'Use at most $decimals decimals';
  }
  return null;
}

/// Barcode is optional, but if typed it must be 8 to 14 digits (EAN/UPC).
String? validateBarcode(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  if (!RegExp(r'^\d{8,14}$').hasMatch(text)) {
    return 'A barcode has 8 to 14 digits';
  }
  return null;
}
