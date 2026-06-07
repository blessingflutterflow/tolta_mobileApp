import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../data/mock_home_data.dart';
import '../providers/home_provider.dart';

class CategorySection extends ConsumerWidget {
  const CategorySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider);

    return SizedBox(
      height: 88,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.screenPaddingH,
        itemCount: MockHomeData.categories.length,
        itemBuilder: (context, i) {
          final cat    = MockHomeData.categories[i];
          final active = selected == i;
          return Padding(
            padding: EdgeInsets.only(
              right: i < MockHomeData.categories.length - 1 ? AppSpacing.md : 0,
            ),
            child: GestureDetector(
              onTap: () => ref.read(selectedCategoryProvider.notifier).state = i,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: active ? AppColors.dark : AppColors.surface,
                      borderRadius: AppRadius.mdBr,
                      border: active ? null : Border.all(color: AppColors.divider),
                    ),
                    child: Icon(
                      cat.icon,
                      size: 24,
                      color: active ? AppColors.primary : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name,
                    style: AppTypography.caption.copyWith(
                      color: active ? AppColors.dark : AppColors.muted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
