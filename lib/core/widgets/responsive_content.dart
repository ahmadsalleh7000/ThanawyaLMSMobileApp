import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Scrollable reading width that also accommodates large text and keyboards.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = AppDimensions.contentMaxWidth,
  });
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final gutter = constraints.maxWidth >= AppDimensions.tabletBreakpoint
            ? AppSpacing.xl
            : AppSpacing.md;
        return SingleChildScrollView(
          padding: EdgeInsets.all(gutter),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}
