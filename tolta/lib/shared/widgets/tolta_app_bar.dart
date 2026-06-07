import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum ToltaAppBarVariant { dark, light }

class ToltaAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final ToltaAppBarVariant variant;
  final bool showBack;
  final List<Widget>? actions;
  final Widget? bottom;
  final double bottomHeight;
  final VoidCallback? onBack;

  const ToltaAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.variant = ToltaAppBarVariant.dark,
    this.showBack = true,
    this.actions,
    this.bottom,
    this.bottomHeight = 0,
    this.onBack,
  });

  bool get _isDark => variant == ToltaAppBarVariant.dark;

  Color get _bgColor => _isDark ? AppColors.dark : AppColors.white;
  Color get _fgColor => _isDark ? AppColors.white : AppColors.dark;

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + bottomHeight);

  @override
  Widget build(BuildContext context) {
    final canPop = context.canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: AppBar(
        backgroundColor: _bgColor,
        foregroundColor: _fgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: (showBack && canPop)
            ? IconButton(
                onPressed: onBack ?? () => context.pop(),
                icon: Icon(
                  PhosphorIcons.arrowLeft(),
                  color: _fgColor,
                  size: 22,
                ),
              )
            : null,
        title: titleWidget ??
            (title != null
                ? Text(
                    title!,
                    style: AppTypography.headingSmall.copyWith(color: _fgColor),
                  )
                : null),
        actions: actions != null
            ? [
                ...actions!,
                const SizedBox(width: AppSpacing.sm),
              ]
            : null,
        bottom: bottom != null
            ? PreferredSize(
                preferredSize: Size.fromHeight(bottomHeight),
                child: bottom!,
              )
            : null,
      ),
    );
  }
}

class ToltaIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double size;

  const ToltaIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.backgroundColor,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.surface,
          borderRadius: AppRadius.pillBr,
        ),
        alignment: Alignment.center,
        child: icon,
      ),
    );
  }
}
