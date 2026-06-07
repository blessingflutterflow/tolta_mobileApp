import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../data/mock_home_data.dart';

class StoreCard extends StatelessWidget {
  final MockStore store;
  final VoidCallback? onTap;

  const StoreCard({super.key, required this.store, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ??
          () => context.push(
                AppRoutes.storeProfilePath(
                  store.name.toLowerCase().replaceAll(' ', '-').replaceAll("'", ''),
                ),
                extra: store,
              ),
      child: Container(
        width: 210,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.lgBr,
          boxShadow: AppShadows.card,
          border: Border.all(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image hero
            SizedBox(
              height: 120,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _StoreImage(store: store),
                  // Bottom scrim for badge readability
                  Positioned(
                    left: 0, right: 0, bottom: 0,
                    height: 48,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.35),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Open badge
                  Positioned(
                    top: 10, left: 10,
                    child: ToltaStatusBadge(
                      label: store.isOpen ? 'Open' : 'Closed',
                      variant: store.isOpen
                          ? ToltaBadgeVariant.success
                          : ToltaBadgeVariant.muted,
                    ),
                  ),
                  // Rating badge
                  Positioned(
                    top: 10, right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.dark.withValues(alpha: 0.75),
                        borderRadius: AppRadius.pillBr,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIcons.star(PhosphorIconsStyle.fill),
                            size: 11,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            store.rating.toString(),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(store.name, style: AppTypography.labelLarge, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(store.type, style: AppTypography.bodySmall, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill), size: 12, color: AppColors.muted),
                      const SizedBox(width: 3),
                      Text(store.deliveryTime, style: AppTypography.caption.copyWith(letterSpacing: 0)),
                      const SizedBox(width: AppSpacing.sm),
                      Container(width: 3, height: 3, decoration: const BoxDecoration(color: AppColors.muted, shape: BoxShape.circle)),
                      const SizedBox(width: AppSpacing.sm),
                      Text(store.distance, style: AppTypography.caption.copyWith(letterSpacing: 0)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Min. R${store.minOrder.toStringAsFixed(0)}',
                    style: AppTypography.caption.copyWith(color: AppColors.muted, letterSpacing: 0),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreImage extends StatelessWidget {
  final MockStore store;
  const _StoreImage({required this.store});

  Widget _gradient() => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: store.gradient,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (store.imageUrl == null) return _gradient();
    return CachedNetworkImage(
      imageUrl: store.imageUrl!,
      fit: BoxFit.cover,
      placeholder: (_, _) => _gradient(),
      errorWidget: (_, _, _) => _gradient(),
    );
  }
}

class StoreCardRow extends StatelessWidget {
  final List<MockStore> stores;
  final ValueChanged<MockStore>? onStoreTap;

  const StoreCardRow({super.key, required this.stores, this.onStoreTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 240,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.screenPaddingH,
        itemCount: stores.length,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(right: i < stores.length - 1 ? AppSpacing.md : 0),
          child: StoreCard(
            store: stores[i],
            onTap: onStoreTap != null ? () => onStoreTap!(stores[i]) : null,
          ),
        ),
      ),
    );
  }
}
