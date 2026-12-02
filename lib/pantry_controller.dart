import 'package:flutter/foundation.dart';

import 'models/pantry_item.dart';
import 'rules.dart';

/// Holds the list of items and tells the screens when it changes.
/// Screens listen to it with ListenableBuilder and rebuild automatically.
class PantryController extends ChangeNotifier {
  final List<PantryItem> _items = [];

  int get count => _items.length;

  /// The items in my sort order (Rule B: by expiry date).
  List<PantryItem> sortedItems(DateTime today) => sortItems(_items, today);

  PantryItem? findById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void add(PantryItem item) {
    _items.add(item);
    notifyListeners();
  }

  void update(PantryItem item) {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index == -1) return;
    _items[index] = item;
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}
