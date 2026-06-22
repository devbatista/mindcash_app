import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    required this.height,
    this.alignment = Alignment.center,
    super.key,
  });

  final double height;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final asset = brightness == Brightness.dark
        ? 'assets/branding/logo-branco.png'
        : 'assets/branding/logo.png';

    return Image.asset(
      asset,
      height: height,
      alignment: alignment,
      semanticLabel: 'MindCash',
    );
  }
}
