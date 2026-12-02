import 'dart:async';

import 'package:flutter/material.dart';

import 'pantry_controller.dart';
import 'screens/list_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/rates_service.dart';
import 'services/storage.dart';
import 'theme.dart';

Future<void> main() async {
  // Needed before using plugins (shared_preferences) in main().
  WidgetsFlutterBinding.ensureInitialized();
  final storage = PantryStorage();
  final controller = PantryController(storage: storage);
  await controller.load(); // read the saved items from the phone
  final accepted = await storage.hasAcceptedTerms();
  // Today's exchange rates, in the background (the app does not wait).
  unawaited(RatesService().refresh());
  runApp(
    PocketPantryApp(
      controller: controller,
      storage: storage,
      acceptedTerms: accepted,
    ),
  );
}

class PocketPantryApp extends StatefulWidget {
  final PantryController controller;
  final PantryStorage storage;
  final bool acceptedTerms;

  const PocketPantryApp({
    super.key,
    required this.controller,
    required this.storage,
    this.acceptedTerms = true,
  });

  @override
  State<PocketPantryApp> createState() => _PocketPantryAppState();
}

class _PocketPantryAppState extends State<PocketPantryApp> {
  late bool _accepted = widget.acceptedTerms;

  Future<void> _accept() async {
    await widget.storage.acceptTerms();
    setState(() => _accepted = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketPantry',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: _accepted
          ? ListScreen(controller: widget.controller)
          : WelcomeScreen(onAccept: _accept),
    );
  }
}
