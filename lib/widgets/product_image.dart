import 'package:flutter/material.dart';

import '../theme.dart';

/// Rounded square with the first letter of the product name, e.g. [ M ]
/// for "Milk". It gives every row a recognisable picture without asking the
/// user for anything extra.
class ProductAvatar extends StatelessWidget {
  final String name;
  final double size;
  const ProductAvatar({super.key, required this.name, this.size = 52});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: brandLight,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          color: brand,
        ),
      ),
    );
  }
}
