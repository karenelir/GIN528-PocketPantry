import 'package:flutter/material.dart';

import 'pantry_controller.dart';
import 'screens/list_screen.dart';
import 'theme.dart';

void main() {
  runApp(PocketPantryApp(controller: PantryController()));
}

class PocketPantryApp extends StatelessWidget {
  final PantryController controller;
  const PocketPantryApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketPantry',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ListScreen(controller: controller),
    );
  }
}
