import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// The three possible outcomes of a lookup.
enum LookupStatus { found, notFound, noConnection }

class LookupResult {
  final LookupStatus status;
  final String? productName; // only set when status == found
  final String? imageUrl; // product photo, when Open Food Facts has one
  const LookupResult(this.status, [this.productName, this.imageUrl]);
}

/// Calls the Open Food Facts web service to get a product name from a barcode.
class BarcodeService {
  final http.Client _client;

  /// A client can be passed in tests (MockClient) so no real network is used.
  BarcodeService({http.Client? client}) : _client = client ?? http.Client();

  /// The exact request given in the exam (product name only).
  static Uri urlFor(String barcode) => Uri.parse(
    'https://world.openfoodfacts.org/api/v2/product/$barcode.json'
    '?fields=product_name',
  );

  /// A second, separate request for the product photo, so the exam request
  /// above stays unchanged.
  static Uri imageUrlFor(String barcode) => Uri.parse(
    'https://world.openfoodfacts.org/api/v2/product/$barcode.json'
    '?fields=image_front_url',
  );

  static const _headers = {
    // Open Food Facts asks apps to identify themselves.
    'User-Agent': 'PocketPantry/1.0 (Flutter student project)',
  };

  Future<LookupResult> lookup(String barcode) async {
    try {
      final response = await _client
          .get(urlFor(barcode), headers: _headers)
          .timeout(const Duration(seconds: 10));

      // Unknown products come back as 404 with {"status": 0}.
      if (response.statusCode == 404) {
        return const LookupResult(LookupStatus.notFound);
      }
      if (response.statusCode != 200) {
        return const LookupResult(LookupStatus.noConnection);
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final product = json['product'] as Map<String, dynamic>?;
      final name = (product?['product_name'] as String?)?.trim() ?? '';
      if (json['status'] == 0 || name.isEmpty) {
        return const LookupResult(LookupStatus.notFound);
      }
      return LookupResult(LookupStatus.found, name, await _photo(barcode));
    } on TimeoutException {
      return const LookupResult(LookupStatus.noConnection); // too slow
    } catch (_) {
      // No internet (ClientException / SocketException) or a reply that is
      // not valid JSON: for the user both mean "try again later".
      return const LookupResult(LookupStatus.noConnection);
    }
  }

  /// The photo is optional: any problem simply means "no photo".
  Future<String?> _photo(String barcode) async {
    try {
      final response = await _client
          .get(imageUrlFor(barcode), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final product = json['product'] as Map<String, dynamic>?;
      final url = (product?['image_front_url'] as String?)?.trim() ?? '';
      return url.startsWith('https://') ? url : null;
    } catch (_) {
      return null;
    }
  }
}
