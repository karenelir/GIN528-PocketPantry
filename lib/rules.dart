// My personal rules, worked out from my student ID 202301022.
//
// A. Soon threshold: last digit is 2            -> 4 days
// B. Sort order:     second-to-last digit is 2  -> even -> by expiry date
// C. Extra field:    2+0+2+3+0+1+0+2+2 = 12, 12 % 3 = 0 -> Price
//
// Everything in this file is pure Dart (no widgets), so it is easy to test
// in test/rules_test.dart.

import 'package:intl/intl.dart';

import 'currency.dart';
import 'models/pantry_item.dart';

/// Rule A: an item is "Soon" when it has 0..4 days left (both included).
const int soonThresholdDays = 4;

/// Name limit from the exam (at most 40 characters).
const int maxNameLength = 40;

enum ItemStatus { expired, soon, ok }

/// Removes the time part so only calendar days are compared.
/// UTC is used so daylight-saving changes cannot make a day 23 or 25 hours.
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// daysLeft = expiry date minus today, in calendar days.
int daysLeft(DateTime expiry, DateTime today) {
  return dateOnly(expiry).difference(dateOnly(today)).inDays;
}

/// Status rule: < 0 -> Expired, 0..threshold -> Soon, above -> OK.
ItemStatus statusFor(int days) {
  if (days < 0) return ItemStatus.expired;
  if (days <= soonThresholdDays) return ItemStatus.soon;
  return ItemStatus.ok;
}

String statusLabel(ItemStatus status) {
  switch (status) {
    case ItemStatus.expired:
      return 'Expired';
    case ItemStatus.soon:
      return 'Soon';
    case ItemStatus.ok:
      return 'OK';
  }
}

/// Text such as "in 3 days", "in 1 day", "today", "1 day ago", "2 days ago".
String daysText(int days) {
  if (days == 0) return 'today';
  if (days == 1) return 'in 1 day';
  if (days > 1) return 'in $days days';
  if (days == -1) return '1 day ago';
  return '${-days} days ago';
}

/// Rule C: price shown with the currency, e.g. "3.50 USD". USD and EUR use
/// two decimals; LBP has none ("89,500 LBP"). Thousands get a comma.
String formatPrice(double price, [String code = defaultCurrency]) {
  final c = currencyOf(code);
  final pattern = c.decimals == 0 ? '#,##0' : '#,##0.00';
  return '${NumberFormat(pattern, 'en_US').format(price)} ${c.code}';
}

/// Rule B: sort by expiry date. Fewest days left first; items with the same
/// days left are ordered A-Z by name (case-insensitive).
/// Returns a new sorted list and leaves the original list unchanged.
List<PantryItem> sortItems(List<PantryItem> items, DateTime today) {
  final sorted = List<PantryItem>.from(items);
  sorted.sort((a, b) {
    final byDays = daysLeft(
      a.expiry,
      today,
    ).compareTo(daysLeft(b.expiry, today));
    if (byDays != 0) return byDays;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return sorted;
}
