import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_pantry/main.dart';
import 'package:pocket_pantry/models/pantry_item.dart';
import 'package:pocket_pantry/pantry_controller.dart';
import 'package:pocket_pantry/screens/form_screen.dart';
import 'package:pocket_pantry/services/barcode_service.dart';
import 'package:pocket_pantry/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Fake, empty shared_preferences in memory for every test.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Phone-sized screen (360 x 780) instead of the default 800 x 600.
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Widget app(PantryController c, {bool accepted = true}) => PocketPantryApp(
    controller: c,
    storage: PantryStorage(),
    acceptedTerms: accepted,
  );

  testWidgets('empty list shows the message and count 0', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(PantryController()));
    expect(find.text('PocketPantry (0)'), findsOneWidget);
    expect(find.text('Your pantry is empty'), findsOneWidget);
  });

  testWidgets('first launch asks to accept the terms', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(PantryController(), accepted: false));
    expect(find.text('Next'), findsOneWidget);
    await tester.tap(find.text('Skip')); // jump to the last page
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your pantry is empty'), findsOneWidget);
  });

  testWidgets('saving an empty form shows errors and saves nothing', (
    tester,
  ) async {
    phone(tester);
    final controller = PantryController();
    await tester.pumpWidget(app(controller));
    await tester.tap(find.byTooltip('Add item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Choose an expiry date'), findsOneWidget);
    expect(
      find.text('Price is required (use 0 if it was free)'),
      findsOneWidget,
    );
    expect(controller.count, 0);
  });

  testWidgets('items are still there after the app restarts', (tester) async {
    phone(tester);
    final first = PantryController();
    await first.add(
      PantryItem(id: '1', name: 'Milk', expiry: DateTime.now(), price: 1.25),
    );

    // A new controller reads from the same (mock) storage, like reopening.
    final reopened = PantryController();
    await reopened.load();
    await tester.pumpWidget(app(reopened));
    expect(find.text('PocketPantry (1)'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    // Days text and price are one line in the row.
    expect(find.text('today  ·  1.25 USD', findRichText: true), findsOneWidget);
    expect(find.text('Soon'), findsWidgets);
  });

  testWidgets('changing the currency converts the price', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(PantryController()));
    await tester.tap(find.byTooltip('Add item'));
    await tester.pumpAndSettle();
    final price = find.widgetWithText(TextFormField, 'Price *');
    await tester.enterText(price, '1');
    await tester.ensureVisible(find.text('USD'));
    await tester.tap(find.text('USD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LBP').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '89500'), findsOneWidget);
    expect(find.text('≈ 1.00 USD'), findsOneWidget);
  });

  testWidgets('a scanned barcode is looked up and fills the name', (
    tester,
  ) async {
    phone(tester);
    final service = BarcodeService(
      client: MockClient(
        (_) async => http.Response(
          '{"status":1,"product":{"product_name":"Nutella"}}',
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FormScreen(
          barcodeService: service,
          scanner: (_) async => '3017624010701', // no camera in a test
        ),
      ),
    );
    await tester.tap(find.text('Scan barcode'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '3017624010701'), findsOneWidget);
    expect(find.text('Found: Nutella'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nutella'), findsOneWidget);
  });

  Future<PantryController> withMilk(WidgetTester tester) async {
    phone(tester);
    final c = PantryController();
    await c.add(
      PantryItem(id: '1', name: 'Milk', expiry: DateTime.now(), price: 1.25),
    );
    await tester.pumpWidget(app(c));
    await tester.tap(find.text('Milk'));
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets('edit opens the form pre-filled with Save Changes', (
    tester,
  ) async {
    await withMilk(tester);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit product'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Milk'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1.25'), findsOneWidget);
  });

  testWidgets('delete dialog: Cancel keeps the item, Delete removes it', (
    tester,
  ) async {
    final c = await withMilk(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Milk?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.count, 1);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(c.count, 0);
    expect(find.text('Your pantry is empty'), findsOneWidget);
  });
}
