/// One food item in the pantry.
class PantryItem {
  final String id; // unique id, used to find the item when editing/deleting
  final String name;
  final DateTime expiry; // only the date part matters
  final double price; // Rule C: my extra field is Price (>= 0)
  final String currency; // "USD" (default), "LBP" or "EUR"
  final String? barcode; // optional, typed or scanned
  final String? imageUrl; // optional product photo from Open Food Facts

  const PantryItem({
    required this.id,
    required this.name,
    required this.expiry,
    required this.price,
    this.currency = 'USD',
    this.barcode,
    this.imageUrl,
  });

  /// Converts the item to a Map so it can be stored as JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    // Store only "yyyy-MM-dd" so time zones cannot shift the date.
    'expiry':
        '${expiry.year.toString().padLeft(4, '0')}-'
        '${expiry.month.toString().padLeft(2, '0')}-'
        '${expiry.day.toString().padLeft(2, '0')}',
    'price': price,
    'currency': currency,
    'barcode': barcode,
    'imageUrl': imageUrl,
  };

  /// Builds an item back from the stored JSON Map.
  factory PantryItem.fromJson(Map<String, dynamic> json) => PantryItem(
    id: json['id'] as String,
    name: json['name'] as String,
    expiry: DateTime.parse(json['expiry'] as String),
    price: (json['price'] as num).toDouble(),
    // Items saved before currencies existed were in USD.
    currency: json['currency'] as String? ?? 'USD',
    barcode: json['barcode'] as String?,
    imageUrl: json['imageUrl'] as String?,
  );
}
