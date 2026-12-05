import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      Theme.of(context).brightness == Brightness.dark
          ? 'assets/branding/tibyan-icon-blue-light.png'
          : 'assets/branding/tibyan-icon-blue-dark.png',
      width: AppDimensions.brandSize,
      height: AppDimensions.brandSize,
    ),
  );
}
