import 'package:flutter/material.dart';

void main() {
  runApp(const PocketPantryApp());
}

class PocketPantryApp extends StatelessWidget {
  const PocketPantryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketPantry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
      ),
      home: const Scaffold(
        body: Center(child: Text('PocketPantry')),
      ),
    );
  }
}
