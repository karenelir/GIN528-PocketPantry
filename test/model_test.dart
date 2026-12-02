import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/models/pantry_item.dart';

void main() {
  test('an item survives a save/load (JSON) round trip', () {
    final item = PantryItem(
      id: '1',
      name: 'Eggs',
      expiry: DateTime(2026, 12, 5),
      price: 89500,
      currency: 'LBP',
      barcode: '3017624010701',
      imageUrl: 'https://images.example/n.jpg',
    );
    final back = PantryItem.fromJson(item.toJson());
    expect(back.id, '1');
    expect(back.name, 'Eggs');
    expect(back.expiry, DateTime(2026, 12, 5));
    expect(back.price, 89500);
    expect(back.currency, 'LBP');
    expect(back.barcode, '3017624010701');
    expect(back.imageUrl, 'https://images.example/n.jpg');
  });

  test('barcode is optional and currency defaults to USD', () {
    final item = PantryItem.fromJson({
      'id': '1',
      'name': 'Milk',
      'expiry': '2026-12-01',
      'price': 1.2,
    });
    expect(item.barcode, isNull);
    expect(item.imageUrl, isNull);
    expect(item.currency, 'USD'); // items saved before currencies existed
    expect(item.toJson()['expiry'], '2026-12-01');
  });
}
