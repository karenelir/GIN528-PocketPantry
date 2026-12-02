import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_pantry/currency.dart';
import 'package:pocket_pantry/rules.dart';
import 'package:pocket_pantry/services/rates_service.dart';
import 'package:pocket_pantry/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Every test starts from the built-in rates (89,500 LBP, 0.92 EUR).
  setUp(() {
    exchangeRates.reset();
    SharedPreferences.setMockInitialValues({});
  });

  test('1 USD converts to 89500 LBP and back', () {
    expect(convert(1, 'USD', 'LBP'), 89500);
    expect(convert(89500, 'LBP', 'USD'), 1);
    expect(convert(3.5, 'USD', 'USD'), 3.5);
  });

  test('conversion is rounded for the target currency', () {
    expect(convert(1, 'USD', 'EUR'), 0.92);
    expect(convert(10, 'EUR', 'USD'), 10.87); // 10 / 0.92 = 10.869...
    expect(convert(1.99, 'USD', 'LBP'), 178105); // no decimals in LBP
  });

  test('price is shown with the right decimals for each currency', () {
    expect(formatPrice(3.5), '3.50 USD');
    expect(formatPrice(89500, 'LBP'), '89,500 LBP');
    expect(formatPrice(2.5, 'EUR'), '2.50 EUR');
    expect(amountText(89500, 'LBP'), '89500');
    expect(amountText(1, 'USD'), '1.00');
  });

  test('LBP: comma is a thousands separator and decimals are refused', () {
    expect(parsePrice('89,500', 'LBP'), 89500);
    expect(validatePrice('89500', 'LBP'), isNull);
    expect(validatePrice('89500.5', 'LBP'), 'LBP has no decimals, e.g. 89500');
  });

  test('the 10,000 USD limit applies in every currency', () {
    expect(validatePrice('895000000', 'LBP'), isNull);
    expect(validatePrice('895000001', 'LBP'), isNotNull);
    expect(validatePrice('9200', 'EUR'), isNull);
    expect(validatePrice('9201', 'EUR'), isNotNull);
  });

  test('live rates are downloaded and used', () async {
    final service = RatesService(
      client: MockClient(
        (_) async => http.Response(
          '{"result":"success","time_last_update_unix":1796169600,'
          '"rates":{"USD":1,"LBP":90000,"EUR":0.9}}',
          200,
        ),
      ),
    );
    await service.refresh();
    expect(convert(1, 'USD', 'LBP'), 90000);
    expect(convert(1, 'USD', 'EUR'), 0.9);
    expect(exchangeRates.updated, isNotNull);
  });

  test('offline: the last saved rates are used', () async {
    final online = RatesService(
      client: MockClient(
        (_) async => http.Response(
          '{"result":"success","time_last_update_unix":1796169600,'
          '"rates":{"LBP":90000,"EUR":0.9}}',
          200,
        ),
      ),
    );
    await online.refresh(); // saves the rates on the "phone"
    exchangeRates.reset(); // like closing the app

    final offline = RatesService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await offline.refresh();
    expect(convert(1, 'USD', 'LBP'), 90000);
  });

  test('offline on first launch: built-in rates', () async {
    final offline = RatesService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await offline.refresh();
    expect(convert(1, 'USD', 'LBP'), 89500);
    expect(exchangeRates.updated, isNull);
  });
}
