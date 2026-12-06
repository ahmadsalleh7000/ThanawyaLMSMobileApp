import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = AppDimensions.brandSize,
    this.onDark,
  });
  final double size;

  /// Background the mark sits on; defaults to the current theme brightness.
  final bool? onDark;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      (onDark ?? Theme.of(context).brightness == Brightness.dark)
          ? 'assets/branding/tibyan-icon-blue-light.png'
          : 'assets/branding/tibyan-icon-blue-dark.png',
      width: size,
      height: size,
      cacheWidth: (size * 3).round(),
    ),
  );
}
