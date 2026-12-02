import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/models/pantry_item.dart';
import 'package:pocket_pantry/rules.dart';

/// Builds an item that expires [days] days after [today].
PantryItem itemIn(String name, int days, DateTime today) => PantryItem(
  id: name,
  name: name,
  expiry: today.add(Duration(days: days)),
  price: 1,
);

void main() {
  final today = DateTime(2026, 12, 2);

  group('Rule A - status (threshold = 4 days)', () {
    test('-1 day left is Expired', () {
      expect(statusFor(-1), ItemStatus.expired);
    });

    test('0 days left (today) is Soon', () {
      expect(statusFor(0), ItemStatus.soon);
    });

    test('4 days left (= my threshold) is Soon', () {
      expect(statusFor(soonThresholdDays), ItemStatus.soon);
      expect(statusFor(4), ItemStatus.soon);
    });

    test('5 days left (threshold + 1) is OK', () {
      expect(statusFor(soonThresholdDays + 1), ItemStatus.ok);
      expect(statusFor(5), ItemStatus.ok);
    });

    test('daysLeft counts calendar days and ignores the time of day', () {
      final lateToday = DateTime(2026, 12, 2, 23, 59);
      expect(daysLeft(DateTime(2026, 12, 3), lateToday), 1);
      expect(daysLeft(DateTime(2026, 12, 2), lateToday), 0);
      expect(daysLeft(DateTime(2026, 11, 30), today), -2);
    });

    test('daysLeft works across months and years', () {
      expect(daysLeft(DateTime(2027, 1, 1), DateTime(2026, 12, 31)), 1);
    });
  });

  group('Rule B - sort by expiry date, ties A-Z by name', () {
    test('fewest days left comes first', () {
      final items = [
        itemIn('Yogurt', 10, today),
        itemIn('Milk', -2, today),
        itemIn('Bread', 3, today),
      ];
      final names = sortItems(items, today).map((e) => e.name).toList();
      expect(names, ['Milk', 'Bread', 'Yogurt']);
    });

    test('same days left: tie broken A-Z by name (case-insensitive)', () {
      final items = [
        itemIn('cheese', 2, today),
        itemIn('Apples', 2, today),
        itemIn('Butter', 2, today),
        itemIn('Zucchini', 1, today),
      ];
      final names = sortItems(items, today).map((e) => e.name).toList();
      expect(names, ['Zucchini', 'Apples', 'Butter', 'cheese']);
    });

    test('sorting does not change the original list', () {
      final items = [itemIn('B', 5, today), itemIn('A', 1, today)];
      sortItems(items, today);
      expect(items.first.name, 'B');
    });
  });

  group('Display texts', () {
    test('days text', () {
      expect(daysText(3), 'in 3 days');
      expect(daysText(1), 'in 1 day');
      expect(daysText(0), 'today');
      expect(daysText(-1), '1 day ago');
      expect(daysText(-2), '2 days ago');
    });

    test('Rule C - price with two decimals and currency', () {
      expect(formatPrice(3.5), '3.50 USD');
      expect(formatPrice(0), '0.00 USD');
    });
  });
}
