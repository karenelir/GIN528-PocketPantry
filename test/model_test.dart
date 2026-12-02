import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/models/pantry_item.dart';

void main() {
  test('an item survives a save/load (JSON) round trip', () {
    final item = PantryItem(
      id: '1',
      name: 'Eggs',
      expiry: DateTime(2026, 12, 5),
      price: 3.5,
      barcode: '3017624010701',
    );
    final back = PantryItem.fromJson(item.toJson());
    expect(back.id, '1');
    expect(back.name, 'Eggs');
    expect(back.expiry, DateTime(2026, 12, 5));
    expect(back.price, 3.5);
    expect(back.barcode, '3017624010701');
  });

  test('the barcode is optional', () {
    final item = PantryItem.fromJson({
      'id': '1',
      'name': 'Milk',
      'expiry': '2026-12-01',
      'price': 1.2,
    });
    expect(item.barcode, isNull);
    expect(item.toJson()['expiry'], '2026-12-01');
  });
}
