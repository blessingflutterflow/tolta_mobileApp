import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../data/mock_home_data.dart';

class BulkDealsSection extends StatelessWidget {
  const BulkDealsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.screenPaddingH,
        itemCount: MockHomeData.bulkDeals.length,
        itemBuilder: (context, i) {
          final deal = MockHomeData.bulkDeals[i];
          final saving = deal.unitPrice - deal.bulkPrice;
          return Padding(
            padding: EdgeInsets.only(
              right: i < MockHomeData.bulkDeals.length - 1 ? AppSpacing.md : 0,
            ),
            child: Container(
              width: 230,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: deal.gradient,
                ),
                borderRadius: AppRadius.lgBr,
                boxShadow: AppShadows.md,
              ),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'BUY ${deal.bulkQty}',
                          style: AppTypography.eyebrow.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          deal.name,
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'R${deal.bulkPrice.toStringAsFixed(2)} ea',
                              style: AppTypography.priceText.copyWith(
                                color: AppColors.primary,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'R${deal.unitPrice.toStringAsFixed(2)}',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.white.withValues(alpha: 0.5),
                                decoration: TextDecoration.lineThrough,
                                decorationColor:
                                    AppColors.white.withValues(alpha: 0.5),
                                letterSpacing: 0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadius.mdBr,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'SAVE',
                              style: AppTypography.eyebrow.copyWith(
                                color: AppColors.dark,
                                fontSize: 9,
                              ),
                            ),
                            Text(
                              'R${saving.toStringAsFixed(2)}',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Icon(
                        PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                        size: 14,
                        color: AppColors.white.withValues(alpha: 0.5),
                      ),
                    ],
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
