// Renders the PocketPantry app icon (same basket + leaf as the in-app logo)
// into every Android and iOS icon file, and the iOS launch image.
// Run: flutter test tool/icon_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/theme.dart';

const fontDir = 'C:/src/flutter/bin/cache/artifacts/material_fonts';
const res = '../android/app/src/main/res';
const ios = '../ios/Runner/Assets.xcassets';

Future<void> loadIconFont() async {
  final bytes = ByteData.sublistView(
    File('$fontDir/materialicons-regular.otf').readAsBytesSync(),
  );
  await (FontLoader('MaterialIcons')..addFont(Future.value(bytes))).load();
}

const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF5A9E73), brandGreen],
);

/// White basket with a yellow leaf badge, on a 1024 x 1024 canvas.
/// [scale] < 1 keeps it inside the Android adaptive-icon safe zone.
Widget _mark(double scale) => Center(
  child: SizedBox(
    width: 620 * scale,
    height: 620 * scale,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Center(
          child: Icon(
            Icons.shopping_basket_rounded,
            color: Colors.white,
            size: 560 * scale,
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: Container(
            width: 210 * scale,
            height: 210 * scale,
            decoration: BoxDecoration(
              color: const Color(0xFFF2C14E),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 18 * scale),
            ),
            child: Icon(Icons.eco, color: brandGreen, size: 120 * scale),
          ),
        ),
      ],
    ),
  ),
);

/// Full square (iOS rounds the corners itself).
final Widget square = DecoratedBox(
  decoration: const BoxDecoration(gradient: _gradient),
  child: _mark(1),
);

/// Rounded square with transparent corners (old Android, launch image).
final Widget rounded = Padding(
  padding: const EdgeInsets.all(40),
  child: DecoratedBox(
    decoration: BoxDecoration(
      gradient: _gradient,
      borderRadius: BorderRadius.circular(260),
    ),
    child: _mark(0.92),
  ),
);

/// Android 8+ adaptive icon foreground (background is a gradient drawable).
final Widget foreground = _mark(0.6);

/// Draws [child] on a 1024 canvas and saves it at [px] x [px] pixels.
Future<void> render(WidgetTester t, Widget child, int px, String file) async {
  t.view.physicalSize = Size(px.toDouble(), px.toDouble());
  t.view.devicePixelRatio = px / 1024;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(child: SizedBox.expand(child: child)),
    ),
  );
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile(file),
  );
}

void main() {
  setUpAll(loadIconFont);

  const densities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  densities.forEach((name, d) {
    testWidgets('android $name', (t) async {
      await render(
        t,
        rounded,
        (48 * d).round(),
        '$res/mipmap-$name/ic_launcher.png',
      );
      await render(
        t,
        foreground,
        (108 * d).round(),
        '$res/mipmap-$name/ic_launcher_foreground.png',
      );
    });
  });

  const iosIcons = {
    '1024x1024@1x': 1024,
    '20x20@1x': 20,
    '20x20@2x': 40,
    '20x20@3x': 60,
    '29x29@1x': 29,
    '29x29@2x': 58,
    '29x29@3x': 87,
    '40x40@1x': 40,
    '40x40@2x': 80,
    '40x40@3x': 120,
    '60x60@2x': 120,
    '60x60@3x': 180,
    '76x76@1x': 76,
    '76x76@2x': 152,
    '83.5x83.5@2x': 167,
  };
  testWidgets('ios icons', (t) async {
    for (final e in iosIcons.entries) {
      await render(
        t,
        square,
        e.value,
        '$ios/AppIcon.appiconset/Icon-App-${e.key}.png',
      );
    }
  });

  testWidgets('ios launch image', (t) async {
    await render(t, rounded, 120, '$ios/LaunchImage.imageset/LaunchImage.png');
    await render(
      t,
      rounded,
      240,
      '$ios/LaunchImage.imageset/LaunchImage@2x.png',
    );
    await render(
      t,
      rounded,
      360,
      '$ios/LaunchImage.imageset/LaunchImage@3x.png',
    );
  });
}
