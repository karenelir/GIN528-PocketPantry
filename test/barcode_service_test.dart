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
        called ??= request.url; // the first request is the exam one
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

  test('the photo comes from a second request', () async {
    final urls = <String>[];
    final service = BarcodeService(
      client: MockClient((request) async {
        urls.add(request.url.toString());
        return request.url.query.contains('image_front_url')
            ? http.Response(
                '{"product":{"image_front_url":"https://images.example/n.jpg"}}',
                200,
              )
            : http.Response(
                '{"status":1,"product":{"product_name":"Nutella"}}',
                200,
              );
      }),
    );
    final result = await service.lookup('3017624010701');
    expect(urls, [
      'https://world.openfoodfacts.org/api/v2/product/3017624010701.json?fields=product_name',
      'https://world.openfoodfacts.org/api/v2/product/3017624010701.json?fields=image_front_url',
    ]);
    expect(result.imageUrl, 'https://images.example/n.jpg');
  });

  test('no photo does not stop the name from being found', () async {
    var calls = 0;
    final service = BarcodeService(
      client: MockClient((request) async {
        calls++;
        if (calls == 2) throw http.ClientException('offline');
        return http.Response(
          '{"status":1,"product":{"product_name":"Nutella"}}',
          200,
        );
      }),
    );
    final result = await service.lookup('3017624010701');
    expect(result.status, LookupStatus.found);
    expect(result.productName, 'Nutella');
    expect(result.imageUrl, isNull);
  });
}
