import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../currency.dart';

/// Downloads today's exchange rates (free ExchangeRate-API, no key needed)
/// and keeps the last ones on the phone, so conversion still works offline.
/// Only a plain request for "rates against USD" is sent: no user data.
class RatesService {
  static final url = Uri.parse('https://open.er-api.com/v6/latest/USD');
  static const _key = 'exchange_rates_v1';

  final http.Client _client;
  RatesService({http.Client? client}) : _client = client ?? http.Client();

  /// Saved rates first (instant), then fresh ones from the internet.
  /// Never throws: on any problem the rates already in use stay.
  Future<void> refresh() async {
    await _loadSaved();
    try {
      final response = await _client
          .get(url)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['result'] != 'success') return;
      final rates = (json['rates'] as Map<String, dynamic>).map(
        (code, value) => MapEntry(code, (value as num).toDouble()),
      );
      final when = DateTime.fromMillisecondsSinceEpoch(
        (json['time_last_update_unix'] as num).toInt() * 1000,
        isUtc: true,
      );
      exchangeRates.update(rates, when);
      await _save();
    } catch (_) {
      // Offline or unexpected reply: keep the saved / built-in rates.
    }
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_key);
    if (text == null) return;
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      exchangeRates.update(
        (json['rates'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        ),
        DateTime.parse(json['updated'] as String),
      );
    } catch (_) {
      // Damaged value: ignore it.
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'updated': exchangeRates.updated!.toIso8601String(),
        'rates': {
          for (final c in currencies) c.code: exchangeRates.perUsd(c.code),
        },
      }),
    );
  }
}
