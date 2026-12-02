import 'package:flutter/material.dart';

import 'rules.dart';

// ---------------------------------------------------------------------------
// Colours: light cream background, soft green brand colour, white rounded
// cards. Each status has a colour AND an icon AND a word, so it is never
// shown by colour alone (lecture 2: "use good coding techniques (color,
// style)", and colour-blind users).
// ---------------------------------------------------------------------------
const Color cream = Color(0xFFFAF7F0); // page background
const Color brandGreen = Color(0xFF3B7A57); // primary
const Color brandGreenLight = Color(0xFFE3EFE6); // soft green surfaces
const Color ink = Color(0xFF1F2A24); // main text
const Color muted = Color(0xFF6B756F); // secondary text
const Color line = Color(0xFFECE7DC); // card borders
const Color dangerRed = Color(0xFFC94040);

/// Font used where a style is set directly in the theme (app bar, buttons).
/// Roboto is the Android system font; iOS falls back to its own system font.
const String appFont = 'Roboto';

Color statusColor(ItemStatus s) {
  switch (s) {
    case ItemStatus.expired:
      return const Color(0xFFD14343); // red
    case ItemStatus.soon:
      return const Color(0xFFE07B1A); // orange
    case ItemStatus.ok:
      return const Color(0xFF2F8F5B); // green
  }
}

IconData statusIcon(ItemStatus s) {
  switch (s) {
    case ItemStatus.expired:
      return Icons.error_outline_rounded;
    case ItemStatus.soon:
      return Icons.schedule_rounded;
    case ItemStatus.ok:
      return Icons.check_circle_outline_rounded;
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    primary: brandGreen,
    surface: cream,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: cream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: ink,
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: brandGreen, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: brandGreen,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: appFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: appFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandGreen,
      foregroundColor: Colors.white,
      shape: CircleBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}

/// White rounded card used on every screen.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// App logo: a basket in a green rounded square with a small leaf badge
/// ("fresh food"). Optionally followed by the word "PocketPantry".
class PantryLogo extends StatelessWidget {
  final double size;
  final bool showName;
  const PantryLogo({super.key, this.size = 44, this.showName = false});

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5A9E73), brandGreen],
              ),
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Icon(
              Icons.shopping_basket_rounded,
              color: Colors.white,
              size: size * 0.56,
            ),
          ),
          Positioned(
            right: -size * 0.12,
            top: -size * 0.12,
            child: Container(
              padding: EdgeInsets.all(size * 0.06),
              decoration: BoxDecoration(
                color: const Color(0xFFF2C14E),
                shape: BoxShape.circle,
                border: Border.all(color: cream, width: size * 0.05),
              ),
              child: Icon(Icons.eco, color: brandGreen, size: size * 0.22),
            ),
          ),
        ],
      ),
    );
    if (!showName) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.28),
        Text(
          'PocketPantry',
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
            color: brandGreen,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

/// Round icon for a category (or any icon) on a soft tinted background.
class IconBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBubble(this.icon, this.color, {super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

/// Small rounded pill with the status icon and word, e.g. ( ⏱ Soon ).
class StatusBadge extends StatelessWidget {
  final ItemStatus status;
  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon(status), size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            statusLabel(status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small uppercase label above a group of fields ("PRODUCT", "PRICE"...).
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
