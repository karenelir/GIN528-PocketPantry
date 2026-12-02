import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/main.dart';
import 'package:pocket_pantry/pantry_controller.dart';

void main() {
  testWidgets('Empty list shows the empty message and count 0',
      (tester) async {
    await tester.pumpWidget(PocketPantryApp(controller: PantryController()));
    expect(find.text('PocketPantry (0)'), findsOneWidget);
    expect(find.text('Your pantry is empty'), findsOneWidget);
  });
}
