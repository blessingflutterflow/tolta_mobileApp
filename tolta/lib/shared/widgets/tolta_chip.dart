import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class ToltaChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? icon;
  final Widget? selectedIcon;

  const ToltaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.selectedIcon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.white,
          borderRadius: AppRadius.pillBr,
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.divider,
            width: 1.5,
          ),
          boxShadow: selected ? null : AppShadows.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null || selectedIcon != null) ...[
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: selected
                    ? (selectedIcon ?? icon)!
                    : icon!,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.chipLabel.copyWith(
                color: selected ? AppColors.white : AppColors.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ToltaChipRow extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<Widget>? icons;

  const ToltaChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.icons,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: AppSpacing.screenPaddingH,
      child: Row(
        children: List.generate(labels.length, (i) {
          return Padding(
            padding: EdgeInsets.only(right: i < labels.length - 1 ? AppSpacing.sm : 0),
            child: ToltaChip(
              label: labels[i],
              selected: selectedIndex == i,
              onTap: () => onSelected(i),
              icon: icons != null && i < icons!.length ? icons![i] : null,
            ),
          );
        }),
      ),
    );
  }
}
