import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_pantry/services/barcode_service.dart';

/// MockClient answers instead of the real server, so these tests do not need
/// internet and always give the same result.
void main() {
  test('calls the right URL and returns the product name', () async {
    Uri? called;
    final service = BarcodeService(
      client: MockClient((request) async {
        called = request.url;
        return http.Response(
          '{"status":1,"product":{"product_name":"Nutella"}}',
          200,
        );
      }),
    );
    final result = await service.lookup('3017624010701');
    expect(
      called.toString(),
      'https://world.openfoodfacts.org/api/v2/product/3017624010701.json?fields=product_name',
    );
    expect(result.status, LookupStatus.found);
    expect(result.productName, 'Nutella');
  });

  test('status 0 means Product not found', () async {
    final service = BarcodeService(
      client: MockClient(
        (_) async => http.Response(
          '{"status":0,"status_verbose":"product not found"}',
          404,
        ),
      ),
    );
    expect(
      (await service.lookup('0000000000000')).status,
      LookupStatus.notFound,
    );
  });

  test('product without a name means Product not found', () async {
    final service = BarcodeService(
      client: MockClient(
        (_) async => http.Response('{"status":1,"product":{}}', 200),
      ),
    );
    expect((await service.lookup('12345678')).status, LookupStatus.notFound);
  });

  test('network error means No connection', () async {
    final service = BarcodeService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(
      (await service.lookup('12345678')).status,
      LookupStatus.noConnection,
    );
  });
}
