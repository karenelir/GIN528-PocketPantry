import 'package:flutter/foundation.dart';

import 'models/pantry_item.dart';
import 'rules.dart';
import 'services/storage.dart';

/// Holds the list of items and tells the screens when it changes.
/// Screens listen to it with ListenableBuilder and rebuild automatically.
/// Every change is also written to the phone storage.
class PantryController extends ChangeNotifier {
  final PantryStorage _storage;
  final List<PantryItem> _items = [];

  PantryController({PantryStorage? storage})
    : _storage = storage ?? PantryStorage();

  int get count => _items.length;

  /// The items in my sort order (Rule B: by expiry date).
  List<PantryItem> sortedItems(DateTime today) => sortItems(_items, today);

  PantryItem? findById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Called once when the app starts.
  Future<void> load() async {
    _items
      ..clear()
      ..addAll(await _storage.loadItems());
    notifyListeners();
  }

  Future<void> add(PantryItem item) async {
    _items.add(item);
    notifyListeners();
    await _storage.saveItems(_items);
  }

  Future<void> update(PantryItem item) async {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index == -1) return;
    _items[index] = item;
    notifyListeners();
    await _storage.saveItems(_items);
  }

  Future<void> remove(String id) async {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    await _storage.saveItems(_items);
  }
}
