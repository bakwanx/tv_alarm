import 'package:flutter/material.dart';

import '../theme/tv_theme.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? EdgeInsets.all(context.tv(20)),
      decoration: BoxDecoration(
        color: TvColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(context.tv(20)),
        border: Border.all(color: TvColors.outline),
      ),
      child: child,
    );
  }
}
