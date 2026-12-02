// Renders every screen to docs/screenshots/*.png at phone size (1080x2340).
// ignore_for_file: invalid_use_of_visible_for_testing_member
// Run: flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_pantry/main.dart';
import 'package:pocket_pantry/models/pantry_item.dart';
import 'package:pocket_pantry/pantry_controller.dart';
import 'package:pocket_pantry/screens/form_screen.dart';
import 'package:pocket_pantry/screens/legal_screen.dart';
import 'package:pocket_pantry/services/barcode_service.dart';
import 'package:pocket_pantry/services/storage.dart';
import 'package:pocket_pantry/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const fontDir = 'C:/src/flutter/bin/cache/artifacts/material_fonts';

ByteData _bytes(String path) =>
    ByteData.sublistView(File(path).readAsBytesSync());

Future<void> loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final f in ['regular', 'medium', 'bold', 'black']) {
    roboto.addFont(Future.value(_bytes('$fontDir/roboto-$f.ttf')));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(Future.value(_bytes('$fontDir/materialicons-regular.otf'))))
      .load();
}

String out(String name) => '../docs/screenshots/$name.png';

void main() {
  // Real shadows for the whole test (the test renderer otherwise draws them
  // as solid black outlines). Reset at the end, as the framework requires.
  void shotTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (t) async {
      debugDisableShadows = false;
      try {
        await body(t);
      } finally {
        debugDisableShadows = true;
      }
    });
  }

  setUpAll(loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<PantryController> seeded() async {
    final c = PantryController();
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, now.day);
    for (final (name, days, price, cur, code) in [
      ('Milk', -1, 1.20, 'USD', null),
      ('Greek yogurt', 0, 0.90, 'USD', null),
      ('Eggs', 2, 3.50, 'USD', '5012345678900'),
      ('Chicken breast', 2, 7.25, 'USD', null),
      ('Strawberries', 4, 4.20, 'EUR', null),
      ('Spinach', 5, 180000.0, 'LBP', null),
      ('Nutella', 40, 5.99, 'USD', '3017624010701'),
      ('Pasta', 120, 1.75, 'USD', null),
    ]) {
      await c.add(
        PantryItem(
          id: name,
          name: name,
          expiry: d.add(Duration(days: days)),
          price: price,
          currency: cur,
          barcode: code,
        ),
      );
    }
    return c;
  }

  Widget app(PantryController c, {bool accepted = true}) => PocketPantryApp(
    controller: c,
    storage: PantryStorage(),
    acceptedTerms: accepted,
  );

  Future<void> snap(WidgetTester t, String name) async {
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(out(name)));
  }

  shotTest('welcome pages', (t) async {
    phone(t);
    await t.pumpWidget(app(PantryController(), accepted: false));
    await snap(t, '01_welcome_1');
    await t.tap(find.text('Next'));
    await snap(t, '01_welcome_2');
    await t.tap(find.text('Next'));
    await snap(t, '01_welcome_3');
  });

  shotTest('empty', (t) async {
    phone(t);
    await t.pumpWidget(app(PantryController()));
    await snap(t, '02_empty');
  });

  shotTest('list', (t) async {
    phone(t);
    await t.pumpWidget(app(await seeded()));
    await snap(t, '03_list');
  });

  shotTest('currency conversion', (t) async {
    phone(t);
    await t.pumpWidget(app(PantryController()));
    await t.tap(find.byTooltip('Add item'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Labneh');
    await t.enterText(find.widgetWithText(TextFormField, 'Price *'), '1');
    await t.ensureVisible(find.text('USD'));
    await t.tap(find.text('USD'));
    await t.pumpAndSettle();
    await snap(t, '04b_currency_menu');
    await t.tap(find.text('LBP').last);
    await t.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await snap(t, '04c_currency_converted');
  });

  shotTest('form errors', (t) async {
    phone(t);
    await t.pumpWidget(app(PantryController()));
    await t.tap(find.byTooltip('Add item'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Price *'), '-2');
    await t.tap(find.text('Save product'));
    await t.pumpAndSettle();
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -900),
    );
    await snap(t, '04_form_errors');
  });

  Future<void> lookup(
    WidgetTester t,
    String body,
    int code,
    String name,
  ) async {
    phone(t);
    final service = BarcodeService(
      client: MockClient((_) async => http.Response(body, code)),
    );
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: FormScreen(barcodeService: service),
      ),
    );
    await t.enterText(
      find.widgetWithText(TextFormField, 'Barcode'),
      code == 200 ? '3017624010701' : '0000000000017',
    );
    await t.tap(find.text('Look up'));
    await snap(t, name);
  }

  shotTest('lookup found', (t) async {
    await lookup(
      t,
      '{"status":1,"product":{"product_name":"Nutella"}}',
      200,
      '05_lookup_found',
    );
  });

  shotTest('lookup not found', (t) async {
    await lookup(t, '{"status":0}', 404, '05b_lookup_not_found');
  });

  shotTest('detail, delete, edit', (t) async {
    phone(t);
    await t.pumpWidget(app(await seeded()));
    await t.tap(find.text('Eggs'));
    await snap(t, '06_detail');
    await t.tap(find.text('Delete'));
    await snap(t, '07_delete_dialog');
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit'));
    await snap(t, '08_edit');
  });

  shotTest('privacy', (t) async {
    phone(t);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const LegalScreen(
          title: 'Privacy Policy',
          sections: privacySections,
        ),
      ),
    );
    await snap(t, '09_privacy');
  });
}
