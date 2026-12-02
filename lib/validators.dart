// Form validators. Each returns null when the value is valid, or the error
// message to show next to the field. They are plain functions so they can be
// unit-tested without building any widget.

import 'rules.dart';

/// Highest price accepted: a "reasonableness check" (lecture 2, error
/// recovery: "Did you really mean to order 5000?").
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

/// Converts the typed text to a number. Accepts "3.5" and "3,5".
double? parsePrice(String? value) {
  final text = (value ?? '').trim().replaceAll(',', '.');
  return double.tryParse(text);
}

/// Rule C: price is a number >= 0 (two decimals at most).
String? validatePrice(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Price is required (use 0 if it was free)';
  final price = parsePrice(text);
  if (price == null || price.isNaN || price.isInfinite) {
    return 'Enter a number, e.g. 3.50';
  }
  if (price < 0) return 'Price cannot be negative';
  if (price > maxPrice) return 'Price looks too high (max $maxPrice)';
  final parts = text.replaceAll(',', '.').split('.');
  if (parts.length == 2 && parts[1].length > 2) {
    return 'Use at most 2 decimals';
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
