import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/tolta_badge.dart';
import '../cart/providers/cart_provider.dart';

class ConsumerShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ConsumerShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: navigationShell,
      bottomNavigationBar: _ConsumerNavBar(
        currentIndex: navigationShell.currentIndex,
        cartCount: cartCount,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class _ConsumerNavBar extends StatelessWidget {
  final int currentIndex;
  final int cartCount;
  final ValueChanged<int> onTap;

  const _ConsumerNavBar({
    required this.currentIndex,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(
                icon: PhosphorIcons.house(),
                activeIcon: PhosphorIcons.house(PhosphorIconsStyle.fill),
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: PhosphorIcons.magnifyingGlass(),
                activeIcon: PhosphorIcons.magnifyingGlass(PhosphorIconsStyle.fill),
                label: 'Browse',
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _CartNavItem(
                selected: currentIndex == 2,
                cartCount: cartCount,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: PhosphorIcons.receipt(),
                activeIcon: PhosphorIcons.receipt(PhosphorIconsStyle.fill),
                label: 'Orders',
                selected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: PhosphorIcons.user(),
                activeIcon: PhosphorIcons.user(PhosphorIconsStyle.fill),
                label: 'Profile',
                selected: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartNavItem extends StatelessWidget {
  final bool selected;
  final int cartCount;
  final VoidCallback onTap;

  const _CartNavItem({
    required this.selected,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.transparent,
                    borderRadius: AppRadius.pillBr,
                  ),
                  child: Icon(
                    selected
                        ? PhosphorIcons.shoppingCart(PhosphorIconsStyle.fill)
                        : PhosphorIcons.shoppingCart(),
                    size: 22,
                    color: selected ? AppColors.dark : AppColors.muted,
                  ),
                ),
                if (cartCount > 0)
                  Positioned(
                    top: -4,
                    right: -2,
                    child: ToltaCountBadge(count: cartCount, size: 16),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Cart',
              style: AppTypography.caption.copyWith(
                color: selected ? AppColors.dark : AppColors.muted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: AppRadius.pillBr,
              ),
              child: Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: selected ? AppColors.dark : AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: selected ? AppColors.dark : AppColors.muted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
