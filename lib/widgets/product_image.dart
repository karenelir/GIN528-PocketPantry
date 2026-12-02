import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// The product photo (from Open Food Facts) in a rounded square. Without a
/// photo, or while offline, the first letter of the name is shown instead,
/// e.g. [ M ] for "Milk".
class ProductAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double size;
  const ProductAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null) return _letter();
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.32),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _letter(),
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : _letter(),
        ),
      ),
    );
  }

  Widget _letter() {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: brandGreenLight,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          color: brandGreen,
        ),
      ),
    );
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
