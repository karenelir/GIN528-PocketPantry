import 'package:flutter/material.dart';

import 'rules.dart';

/// App colours. Each status has a colour AND an icon AND a text label, so the
/// status is never shown by colour alone (colour-blind users, lecture 2:
/// "use good coding techniques (color, style)").
const Color brandGreen = Color(0xFF2E7D32);

Color statusColor(ItemStatus s) {
  switch (s) {
    case ItemStatus.expired:
      return const Color(0xFFC62828); // red
    case ItemStatus.soon:
      return const Color(0xFFEF6C00); // orange
    case ItemStatus.ok:
      return const Color(0xFF2E7D32); // green
  }
}

IconData statusIcon(ItemStatus s) {
  switch (s) {
    case ItemStatus.expired:
      return Icons.error_outline;
    case ItemStatus.soon:
      return Icons.schedule;
    case ItemStatus.ok:
      return Icons.check_circle_outline;
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandGreen);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF6F8F5),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1B1B1B),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Small coloured pill that shows the status word, e.g. [ Soon ].
class StatusBadge extends StatelessWidget {
  final ItemStatus status;
  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
