import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../cart/providers/cart_provider.dart';
import '../../home/data/mock_home_data.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final MockProduct product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;

  double get _lineTotal => widget.product.price * _quantity;

  void _addToCart() {
    ref.read(cartProvider.notifier).add(widget.product, quantity: _quantity);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text('${widget.product.name} added to cart'),
        duration: const Duration(milliseconds: 1200),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeroArea(product: widget.product),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 120,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(widget.product.name, style: AppTypography.headingLarge),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.dark,
                              borderRadius: AppRadius.pillBr,
                            ),
                            child: Text(
                              'R${widget.product.price.toStringAsFixed(2)}',
                              style: AppTypography.labelLarge.copyWith(color: AppColors.white),
                            ),
                          ),
                        ],
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.15, end: 0),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        widget.product.unit,
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                      ).animate(delay: 40.ms).fadeIn(duration: 300.ms),
                      const SizedBox(height: AppSpacing.xl),
                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Text('About this product', style: AppTypography.labelLarge)
                          .animate(delay: 80.ms).fadeIn(duration: 300.ms),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'A quality product sourced from trusted local suppliers. '
                        'Fresh and ready for delivery straight to your door. '
                        'Best value guaranteed — support your community with every order.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.muted, height: 1.7,
                        ),
                      ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
                      const SizedBox(height: AppSpacing.xl),
                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: const [
                          ToltaStatusBadge(label: 'In stock', variant: ToltaBadgeVariant.success),
                          ToltaStatusBadge(label: 'Delivered to door', variant: ToltaBadgeVariant.muted),
                          ToltaStatusBadge(label: 'Soweto & surrounds', variant: ToltaBadgeVariant.muted),
                        ],
                      ).animate(delay: 140.ms).fadeIn(duration: 300.ms),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Floating back
          Positioned(
            top: topPad + 8, left: AppSpacing.lg,
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppColors.dark.withValues(alpha: 0.55),
                  borderRadius: AppRadius.pillBr,
                ),
                child: Icon(PhosphorIcons.arrowLeft(), color: AppColors.white, size: 20),
              ),
            ),
          ),
          // Cart icon
          Positioned(
            top: topPad + 8, right: AppSpacing.lg,
            child: _CartIconButton(),
          ),
        ],
      ),
      bottomNavigationBar: _AddToCartBar(
        quantity: _quantity,
        lineTotal: _lineTotal,
        onDecrement: () { if (_quantity > 1) setState(() => _quantity--); },
        onIncrement: () => setState(() => _quantity++),
        onAddToCart: _addToCart,
      ),
    );
  }
}

class _HeroArea extends StatelessWidget {
  final MockProduct product;
  const _HeroArea({required this.product});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image or gradient
          product.imageUrl != null
              ? CachedNetworkImage(
                  imageUrl: product.imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => _GradientBg(product: product),
                  errorWidget: (_, _, _) => _GradientBg(product: product),
                )
              : _GradientBg(product: product),
          // Overlay for readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.45),
                ],
              ),
            ),
          ),
          // Unit label at bottom
          Positioned(
            left: AppSpacing.xl, bottom: AppSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.2),
                    borderRadius: AppRadius.pillBr,
                  ),
                  child: Text(
                    product.unit,
                    style: AppTypography.labelMedium.copyWith(color: AppColors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientBg extends StatelessWidget {
  final MockProduct product;
  const _GradientBg({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: product.gradient,
        ),
      ),
    );
  }
}

class _CartIconButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);
    return GestureDetector(
      onTap: () => context.go(AppRoutes.cart),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.dark.withValues(alpha: 0.55),
              borderRadius: AppRadius.pillBr,
            ),
            child: Icon(PhosphorIcons.shoppingCart(), color: AppColors.white, size: 20),
          ),
          if (count > 0)
            Positioned(
              top: -4, right: -4,
              child: ToltaCountBadge(count: count, size: 16),
            ),
        ],
      ),
    );
  }
}

class _AddToCartBar extends StatelessWidget {
  final int quantity;
  final double lineTotal;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onAddToCart;

  const _AddToCartBar({
    required this.quantity,
    required this.lineTotal,
    required this.onDecrement,
    required this.onIncrement,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl, AppSpacing.lg, AppSpacing.xl,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.divider, width: 1.5),
              borderRadius: AppRadius.mdBr,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _QtyBtn(icon: PhosphorIcons.minus(PhosphorIconsStyle.bold), onTap: onDecrement, enabled: quantity > 1),
                SizedBox(width: 40, child: Text('$quantity', style: AppTypography.labelLarge, textAlign: TextAlign.center)),
                _QtyBtn(icon: PhosphorIcons.plus(PhosphorIconsStyle.bold), onTap: onIncrement, enabled: true),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ToltaButton(
              label: 'Add to Cart  ·  R${lineTotal.toStringAsFixed(2)}',
              variant: ToltaButtonVariant.dark,
              fullWidth: true,
              size: ToltaButtonSize.large,
              onTap: onAddToCart,
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  const _QtyBtn({required this.icon, required this.onTap, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 44, height: 48,
        alignment: Alignment.center,
        child: Icon(icon, size: 14, color: enabled ? AppColors.dark : AppColors.muted),
      ),
    );
  }
}
