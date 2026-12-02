import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/validators.dart';

void main() {
  final today = DateTime(2026, 12, 2);

  test('name is required and at most 40 characters', () {
    expect(validateName(''), 'Name is required');
    expect(validateName('   '), 'Name is required');
    expect(validateName('a' * 40), isNull);
    expect(validateName('a' * 41), isNotNull);
  });

  test('expiry cannot be in the past when adding, allowed when editing', () {
    expect(validateExpiry(null, today, isAdding: true), isNotNull);
    expect(
      validateExpiry(DateTime(2026, 12, 1), today, isAdding: true),
      'Expiry date cannot be in the past',
    );
    expect(
      validateExpiry(DateTime(2026, 12, 2), today, isAdding: true),
      isNull,
    );
    expect(
      validateExpiry(DateTime(2026, 12, 1), today, isAdding: false),
      isNull,
    );
  });

  test('price must be a number >= 0', () {
    expect(validatePrice(''), isNotNull);
    expect(validatePrice('abc'), 'Enter a number, e.g. 3.50');
    expect(validatePrice('-1'), 'Price cannot be negative');
    expect(validatePrice('0'), isNull);
    expect(validatePrice('3.50'), isNull);
    expect(validatePrice('3,5'), isNull);
    expect(validatePrice('3.555'), 'Use at most 2 decimals');
    expect(validatePrice('20000'), isNotNull);
  });

  test('barcode is optional but must be 8-14 digits', () {
    expect(validateBarcode(''), isNull);
    expect(validateBarcode('3017624010701'), isNull);
    expect(validateBarcode('123'), isNotNull);
  });
}
