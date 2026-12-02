import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pantry_item.dart';

/// Saves data on the phone with shared_preferences (a small key-value store
/// kept by Android/iOS, so it survives closing and reopening the app).
/// The whole item list is stored as one JSON string under a single key.
class PantryStorage {
  static const _itemsKey = 'pantry_items';
  static const _termsKey = 'accepted_terms_v1';

  Future<List<PantryItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_itemsKey);
    if (text == null) return []; // first launch: nothing saved yet
    final list = jsonDecode(text) as List<dynamic>;
    return list
        .map((e) => PantryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveItems(List<PantryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final text = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_itemsKey, text);
  }

  Future<bool> hasAcceptedTerms() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_termsKey) ?? false;
  }

  Future<void> acceptTerms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_termsKey, true);
  }
}
