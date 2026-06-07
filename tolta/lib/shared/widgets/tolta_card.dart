import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

enum ToltaCardVariant { white, yellow, dark }

class ToltaCard extends StatelessWidget {
  final Widget child;
  final ToltaCardVariant variant;
  final EdgeInsets? padding;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final List<BoxShadow>? shadows;
  final Color? color;
  final bool hasBorder;

  const ToltaCard({
    super.key,
    required this.child,
    this.variant = ToltaCardVariant.white,
    this.padding,
    this.borderRadius,
    this.onTap,
    this.shadows,
    this.color,
    this.hasBorder = false,
  });

  Color get _backgroundColor {
    if (color != null) return color!;
    switch (variant) {
      case ToltaCardVariant.white:
        return AppColors.white;
      case ToltaCardVariant.yellow:
        return AppColors.primary;
      case ToltaCardVariant.dark:
        return AppColors.dark;
    }
  }

  List<BoxShadow> get _shadows {
    if (shadows != null) return shadows!;
    switch (variant) {
      case ToltaCardVariant.white:
        return AppShadows.card;
      case ToltaCardVariant.yellow:
        return AppShadows.primary;
      case ToltaCardVariant.dark:
        return AppShadows.md;
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.lgBr;

    return Container(
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: radius,
        boxShadow: _shadows,
        border: hasBorder
            ? Border.all(color: AppColors.divider, width: 1)
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: onTap != null
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  splashColor: AppColors.dark.withValues(alpha: 0.04),
                  highlightColor: AppColors.dark.withValues(alpha: 0.02),
                  child: Padding(
                    padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
                    child: child,
                  ),
                ),
              )
            : Padding(
                padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
                child: child,
              ),
      ),
    );
  }
}
