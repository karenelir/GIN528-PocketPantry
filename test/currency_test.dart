import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/currency.dart';
import 'package:pocket_pantry/rules.dart';
import 'package:pocket_pantry/validators.dart';

void main() {
  test('1 USD converts to 89500 LBP and back', () {
    expect(convert(1, 'USD', 'LBP'), 89500);
    expect(convert(89500, 'LBP', 'USD'), 1);
    expect(convert(3.5, 'USD', 'USD'), 3.5);
  });

  test('conversion is rounded for the target currency', () {
    expect(convert(1, 'USD', 'EUR'), 0.86);
    expect(convert(10, 'EUR', 'USD'), 11.63); // 10 / 0.86 = 11.627...
    expect(convert(1.99, 'USD', 'LBP'), 178105); // no decimals in LBP
  });

  test('price is shown with the right decimals for each currency', () {
    expect(formatPrice(3.5), '3.50 USD');
    expect(formatPrice(89500, 'LBP'), '89,500 LBP');
    expect(formatPrice(2.5, 'EUR'), '2.50 EUR');
    expect(amountText(89500, 'LBP'), '89500');
    expect(amountText(1, 'USD'), '1.00');
  });

  test('LBP: comma is a thousands separator and decimals are refused', () {
    expect(parsePrice('89,500', 'LBP'), 89500);
    expect(validatePrice('89500', 'LBP'), isNull);
    expect(validatePrice('89500.5', 'LBP'), 'LBP has no decimals, e.g. 89500');
  });

  test('the 10,000 USD limit applies in every currency', () {
    expect(validatePrice('895000000', 'LBP'), isNull);
    expect(validatePrice('895000001', 'LBP'), isNotNull);
    expect(validatePrice('8600', 'EUR'), isNull);
    expect(validatePrice('8601', 'EUR'), isNotNull);
  });
}
