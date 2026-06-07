import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../providers/home_provider.dart';

class HomeTopBar extends ConsumerWidget {
  final String userName;
  final int notificationCount;
  final VoidCallback? onNotificationTap;

  const HomeTopBar({
    super.key,
    this.userName = 'there',
    this.notificationCount = 0,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cityAsync = ref.watch(locationCityProvider);
    final city = cityAsync.valueOrNull ?? '...';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 42, height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
              style: AppTypography.headingSmall.copyWith(color: AppColors.dark),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Address
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                      size: 11,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 3),
                    Text('Delivering to', style: AppTypography.caption),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          city,
                          key: ValueKey(city),
                          style: AppTypography.labelMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      PhosphorIcons.caretDown(PhosphorIconsStyle.bold),
                      size: 12,
                      color: AppColors.dark,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Notification bell
          GestureDetector(
            onTap: onNotificationTap ?? () => context.push(AppRoutes.notifications),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.pillBr,
                  ),
                  child: Icon(
                    PhosphorIcons.bell(PhosphorIconsStyle.fill),
                    size: 20,
                    color: AppColors.dark,
                  ),
                ),
                if (notificationCount > 0)
                  Positioned(
                    top: -2, right: -2,
                    child: ToltaCountBadge(count: notificationCount, size: 16),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
