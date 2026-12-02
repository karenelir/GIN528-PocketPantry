import 'dart:io';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme.dart';

/// The product picture: the user's photo if there is one, otherwise the
/// category icon on a soft coloured background.
class ProductImage extends StatelessWidget {
  final FoodCategory category;
  final String? photoPath;
  final double size;
  const ProductImage({
    super.key,
    required this.category,
    this.photoPath,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.32),
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          // If the file cannot be read, fall back to the category icon.
          errorBuilder: (_, _, _) =>
              IconBubble(category.icon, category.color, size: size),
        ),
      );
    }
    return IconBubble(category.icon, category.color, size: size);
  }
}

/// Draws the barcode as black bars with the digits under it.
/// EAN-13 / EAN-8 / UPC-A when the digits are a valid one, otherwise Code 128
/// (which can draw any number).
class BarcodeView extends StatelessWidget {
  final String data;
  final double height;
  const BarcodeView(this.data, {super.key, this.height = 90});

  Barcode _typeFor(String code) {
    for (final type in [Barcode.ean13(), Barcode.ean8(), Barcode.upcA()]) {
      if (type.isValid(code)) return type;
    }
    return Barcode.code128();
  }

  @override
  Widget build(BuildContext context) {
    return BarcodeWidget(
      barcode: _typeFor(data),
      data: data,
      height: height,
      color: ink,
      style: const TextStyle(color: ink, fontSize: 14, letterSpacing: 2),
      errorBuilder: (_, _) => Text(data, style: const TextStyle(color: ink)),
    );
  }
}
