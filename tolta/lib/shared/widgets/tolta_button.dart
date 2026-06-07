import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum ToltaButtonVariant { primary, dark, outlined, ghost }

enum ToltaButtonSize { small, medium, large }

class ToltaButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final ToltaButtonVariant variant;
  final ToltaButtonSize size;
  final bool fullWidth;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;

  const ToltaButton({
    super.key,
    required this.label,
    this.onTap,
    this.variant = ToltaButtonVariant.primary,
    this.size = ToltaButtonSize.medium,
    this.fullWidth = false,
    this.loading = false,
    this.leadingIcon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: _height,
      child: _buildButton(),
    );
  }

  Widget _buildButton() {
    switch (variant) {
      case ToltaButtonVariant.primary:
        return _PrimaryButton(
          label: label,
          onTap: onTap,
          loading: loading,
          leadingIcon: leadingIcon,
          trailingIcon: trailingIcon,
          padding: _padding,
          textStyle: _textStyle,
        );
      case ToltaButtonVariant.dark:
        return _DarkButton(
          label: label,
          onTap: onTap,
          loading: loading,
          leadingIcon: leadingIcon,
          trailingIcon: trailingIcon,
          padding: _padding,
          textStyle: _textStyle,
        );
      case ToltaButtonVariant.outlined:
        return _OutlinedButton(
          label: label,
          onTap: onTap,
          loading: loading,
          leadingIcon: leadingIcon,
          trailingIcon: trailingIcon,
          padding: _padding,
          textStyle: _textStyle,
        );
      case ToltaButtonVariant.ghost:
        return _GhostButton(
          label: label,
          onTap: onTap,
          loading: loading,
          leadingIcon: leadingIcon,
          trailingIcon: trailingIcon,
          padding: _padding,
          textStyle: _textStyle,
        );
    }
  }

  EdgeInsets get _padding {
    switch (size) {
      case ToltaButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 8);
      case ToltaButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 13);
      case ToltaButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 16);
    }
  }

  double get _height {
    switch (size) {
      case ToltaButtonSize.small:
        return 36;
      case ToltaButtonSize.medium:
        return 48;
      case ToltaButtonSize.large:
        return 56;
    }
  }

  TextStyle get _textStyle {
    switch (size) {
      case ToltaButtonSize.small:
        return AppTypography.labelMedium;
      case ToltaButtonSize.medium:
        return AppTypography.buttonText;
      case ToltaButtonSize.large:
        return AppTypography.buttonText.copyWith(fontSize: 16);
    }
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final EdgeInsets padding;
  final TextStyle textStyle;

  const _PrimaryButton({
    required this.label,
    required this.onTap,
    required this.loading,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.padding,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || loading;
    return Material(
      color: disabled ? AppColors.surface : AppColors.primary,
      borderRadius: AppRadius.mdBr,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: AppRadius.mdBr,
        splashColor: AppColors.dark.withValues(alpha: 0.08),
        highlightColor: AppColors.dark.withValues(alpha: 0.04),
        child: Padding(
          padding: padding,
          child: _ButtonContent(
            label: label,
            loading: loading,
            leadingIcon: leadingIcon,
            trailingIcon: trailingIcon,
            textStyle: textStyle.copyWith(
              color: disabled ? AppColors.muted : AppColors.dark,
            ),
            loaderColor: AppColors.dark,
          ),
        ),
      ),
    );
  }
}

class _DarkButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final EdgeInsets padding;
  final TextStyle textStyle;

  const _DarkButton({
    required this.label,
    required this.onTap,
    required this.loading,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.padding,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || loading;
    return Material(
      color: disabled ? AppColors.surface : AppColors.dark,
      borderRadius: AppRadius.mdBr,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: AppRadius.mdBr,
        splashColor: AppColors.white.withValues(alpha: 0.08),
        highlightColor: AppColors.white.withValues(alpha: 0.04),
        child: Padding(
          padding: padding,
          child: _ButtonContent(
            label: label,
            loading: loading,
            leadingIcon: leadingIcon,
            trailingIcon: trailingIcon,
            textStyle: textStyle.copyWith(
              color: disabled ? AppColors.muted : AppColors.white,
            ),
            loaderColor: AppColors.white,
          ),
        ),
      ),
    );
  }
}

class _OutlinedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final EdgeInsets padding;
  final TextStyle textStyle;

  const _OutlinedButton({
    required this.label,
    required this.onTap,
    required this.loading,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.padding,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || loading;
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.mdBr,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: AppRadius.mdBr,
        splashColor: AppColors.dark.withValues(alpha: 0.05),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdBr,
            border: Border.all(
              color: disabled ? AppColors.divider : AppColors.dark,
              width: 1.5,
            ),
          ),
          padding: padding,
          child: _ButtonContent(
            label: label,
            loading: loading,
            leadingIcon: leadingIcon,
            trailingIcon: trailingIcon,
            textStyle: textStyle.copyWith(
              color: disabled ? AppColors.muted : AppColors.dark,
            ),
            loaderColor: AppColors.dark,
          ),
        ),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final EdgeInsets padding;
  final TextStyle textStyle;

  const _GhostButton({
    required this.label,
    required this.onTap,
    required this.loading,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.padding,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (onTap == null || loading) ? null : onTap,
      borderRadius: AppRadius.mdBr,
      child: Padding(
        padding: padding,
        child: _ButtonContent(
          label: label,
          loading: loading,
          leadingIcon: leadingIcon,
          trailingIcon: trailingIcon,
          textStyle: textStyle.copyWith(color: AppColors.primary),
          loaderColor: AppColors.primary,
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  final String label;
  final bool loading;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final TextStyle textStyle;
  final Color loaderColor;

  const _ButtonContent({
    required this.label,
    required this.loading,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.textStyle,
    required this.loaderColor,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(loaderColor),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          leadingIcon!,
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(label, style: textStyle, overflow: TextOverflow.ellipsis, maxLines: 1),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 8),
          trailingIcon!,
        ],
      ],
    );
  }
}
