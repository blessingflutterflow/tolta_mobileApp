import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum ToltaBadgeVariant { primary, success, error, info, warning, muted, dark }

class ToltaCountBadge extends StatelessWidget {
  final int count;
  final double size;

  const ToltaCountBadge({super.key, required this.count, this.size = 18});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      width: count > 9 ? size + 6 : size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.pillBr,
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: AppTypography.caption.copyWith(
          color: AppColors.dark,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

class ToltaStatusBadge extends StatelessWidget {
  final String label;
  final ToltaBadgeVariant variant;
  final Widget? leadingIcon;

  const ToltaStatusBadge({
    super.key,
    required this.label,
    this.variant = ToltaBadgeVariant.primary,
    this.leadingIcon,
  });

  Color get _bgColor {
    switch (variant) {
      case ToltaBadgeVariant.primary:
        return AppColors.primaryLight;
      case ToltaBadgeVariant.success:
        return AppColors.successLight;
      case ToltaBadgeVariant.error:
        return AppColors.errorLight;
      case ToltaBadgeVariant.info:
        return AppColors.infoLight;
      case ToltaBadgeVariant.warning:
        return const Color(0xFFFFF7ED);
      case ToltaBadgeVariant.muted:
        return AppColors.surface;
      case ToltaBadgeVariant.dark:
        return AppColors.dark;
    }
  }

  Color get _textColor {
    switch (variant) {
      case ToltaBadgeVariant.primary:
        return const Color(0xFF92700A);
      case ToltaBadgeVariant.success:
        return AppColors.success;
      case ToltaBadgeVariant.error:
        return AppColors.error;
      case ToltaBadgeVariant.info:
        return AppColors.info;
      case ToltaBadgeVariant.warning:
        return AppColors.warning;
      case ToltaBadgeVariant.muted:
        return AppColors.muted;
      case ToltaBadgeVariant.dark:
        return AppColors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: AppRadius.pillBr,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            leadingIcon!,
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ToltaDotBadge extends StatelessWidget {
  final Color color;
  final double size;

  const ToltaDotBadge({
    super.key,
    this.color = AppColors.success,
    this.size = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
