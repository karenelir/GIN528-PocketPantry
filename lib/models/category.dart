import 'package:flutter/material.dart';

/// Food categories. Each one has a label, an icon and a soft colour so the
/// user recognises a product at a glance (recognition over recall).
enum FoodCategory {
  fruits('Fruits', Icons.apple, Color(0xFFE57373)),
  vegetables('Vegetables', Icons.eco, Color(0xFF66BB6A)),
  dairy('Dairy & Eggs', Icons.local_drink_outlined, Color(0xFF64B5F6)),
  meat('Meat & Fish', Icons.set_meal_outlined, Color(0xFFEF8A62)),
  bakery('Bakery', Icons.bakery_dining_outlined, Color(0xFFC9A26B)),
  grains('Grains & Pasta', Icons.rice_bowl_outlined, Color(0xFFD4A84F)),
  canned('Canned & Jars', Icons.inventory_2_outlined, Color(0xFF9E8CC9)),
  snacks('Snacks & Sweets', Icons.cookie_outlined, Color(0xFFB07A5A)),
  drinks('Drinks', Icons.local_cafe_outlined, Color(0xFF4DB6AC)),
  frozen('Frozen', Icons.ac_unit, Color(0xFF7FA7D9)),
  other('Other', Icons.kitchen_outlined, Color(0xFF8A9A90));

  final String label;
  final IconData icon;
  final Color color;
  const FoodCategory(this.label, this.icon, this.color);

  /// Reads the stored name; unknown or missing values become "other"
  /// (so items saved before categories existed still load).
  static FoodCategory fromName(String? name) {
    for (final c in FoodCategory.values) {
      if (c.name == name) return c;
    }
    return FoodCategory.other;
  }
}
