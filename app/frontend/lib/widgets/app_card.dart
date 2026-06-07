import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.radius = AppRadius.md,
    this.gradient,
    this.border,
    this.shadows = AppShadows.soft,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final Gradient? gradient;
  final BoxBorder? border;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background =
        gradient == null ? (color ?? scheme.surface) : null;

    final decoration = BoxDecoration(
      color: background,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: border,
      boxShadow: shadows,
    );

    final body = AnimatedContainer(
      duration: AppDurations.fast,
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (onTap == null) return body;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        splashColor: AppColors.brand.withValues(alpha: 0.06),
        highlightColor: AppColors.brand.withValues(alpha: 0.04),
        child: body,
      ),
    );
  }
}
