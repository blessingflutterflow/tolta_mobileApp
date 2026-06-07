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
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_card.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final deliveryFee = ref.watch(cartDeliveryFeeProvider);
    final total = ref.watch(cartTotalProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: items.isEmpty ? 'Cart' : 'Cart (${items.length})',
        variant: ToltaAppBarVariant.light,
        showBack: false,
        actions: items.isNotEmpty
            ? [
                TextButton(
                  onPressed: () => ref.read(cartProvider.notifier).clear(),
                  child: Text(
                    'Clear',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: items.isEmpty ? const _EmptyCart() : _CartBody(items: items, subtotal: subtotal, deliveryFee: deliveryFee),
      bottomNavigationBar: items.isEmpty
          ? null
          : _CheckoutBar(total: total),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.pillBr,
              ),
              child: Icon(
                PhosphorIcons.shoppingCart(),
                size: 34,
                color: AppColors.muted,
              ),
            ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
            const SizedBox(height: AppSpacing.xl),
            Text('Your cart is empty', style: AppTypography.headingMedium)
                .animate(delay: 100.ms)
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.2, end: 0),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Browse stores and add items to get started.',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            )
                .animate(delay: 160.ms)
                .fadeIn(duration: 300.ms),
            const SizedBox(height: AppSpacing.xxxl),
            ToltaButton(
              label: 'Browse Stores',
              variant: ToltaButtonVariant.dark,
              onTap: () => context.go(AppRoutes.home),
              leadingIcon: Icon(
                PhosphorIcons.storefront(),
                size: 16,
                color: AppColors.white,
              ),
            )
                .animate(delay: 220.ms)
                .fadeIn(duration: 300.ms),
          ],
        ),
      ),
    );
  }
}

class _CartBody extends ConsumerWidget {
  final List<CartItem> items;
  final double subtotal;
  final double deliveryFee;

  const _CartBody({
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.only(
        top: AppSpacing.lg,
        bottom: AppSpacing.lg,
      ),
      children: [
        // Cart items
        ...items.map((item) => _CartItemTile(
              item: item,
              onRemove: () =>
                  ref.read(cartProvider.notifier).remove(item.product),
              onUpdateQty: (qty) => ref
                  .read(cartProvider.notifier)
                  .updateQuantity(item.product, qty),
            )),
        const SizedBox(height: AppSpacing.xl),
        // Delivery info
        if (subtotal < 350)
          Padding(
            padding: AppSpacing.screenPaddingH,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: AppRadius.mdBr,
              ),
              child: Row(
                children: [
                  Icon(PhosphorIcons.truck(PhosphorIconsStyle.fill),
                      size: 16, color: const Color(0xFF92700A)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Add R${(350 - subtotal).toStringAsFixed(2)} more for free delivery',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF92700A),
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (subtotal < 350) const SizedBox(height: AppSpacing.lg),
        // Order summary
        Padding(
          padding: AppSpacing.screenPaddingH,
          child: ToltaCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _SummaryRow(
                  label: 'Subtotal',
                  value: 'R${subtotal.toStringAsFixed(2)}',
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummaryRow(
                  label: 'Delivery fee',
                  value: deliveryFee == 0
                      ? 'FREE'
                      : 'R${deliveryFee.toStringAsFixed(2)}',
                  valueColor: deliveryFee == 0
                      ? AppColors.success
                      : AppColors.dark,
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                _SummaryRow(
                  label: 'Total',
                  value: 'R${(subtotal + deliveryFee).toStringAsFixed(2)}',
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  final VoidCallback onRemove;
  final ValueChanged<int> onUpdateQty;

  const _CartItemTile({
    required this.item,
    required this.onRemove,
    required this.onUpdateQty,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: AppRadius.mdBr,
            child: SizedBox(
              width: 60,
              height: 60,
              child: item.product.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: item.product.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => _GradientThumb(colors: item.product.gradient),
                      errorWidget: (_, _, _) => _GradientThumb(colors: item.product.gradient),
                    )
                  : _GradientThumb(colors: item.product.gradient),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Name + controls
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name, style: AppTypography.labelMedium),
                Text(
                  item.product.unit,
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                _QuantityControl(
                  quantity: item.quantity,
                  onDecrement: () => onUpdateQty(item.quantity - 1),
                  onIncrement: () => onUpdateQty(item.quantity + 1),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Price + remove
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'R${item.total.toStringAsFixed(2)}',
                style: AppTypography.priceText.copyWith(fontSize: 15),
              ),
              const SizedBox(height: AppSpacing.sm),
              GestureDetector(
                onTap: onRemove,
                child: Icon(
                  PhosphorIcons.trash(),
                  size: 18,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _QuantityControl({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _QtyBtn(icon: PhosphorIcons.minus(PhosphorIconsStyle.bold), onTap: onDecrement),
        SizedBox(
          width: 32,
          child: Text(
            '$quantity',
            style: AppTypography.labelMedium,
            textAlign: TextAlign.center,
          ),
        ),
        _QtyBtn(icon: PhosphorIcons.plus(PhosphorIconsStyle.bold), onTap: onIncrement),
      ],
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.smBr,
          border: Border.all(color: AppColors.divider),
        ),
        child: Icon(icon, size: 12, color: AppColors.dark),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final style = bold ? AppTypography.labelLarge : AppTypography.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(
          value,
          style: bold
              ? AppTypography.priceText.copyWith(fontSize: 16)
              : style.copyWith(color: valueColor ?? AppColors.dark),
        ),
      ],
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  final double total;

  const _CheckoutBar({required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: ToltaButton(
        label: 'Checkout · R${total.toStringAsFixed(2)}',
        variant: ToltaButtonVariant.dark,
        fullWidth: true,
        size: ToltaButtonSize.large,
        onTap: () => context.push(AppRoutes.checkout),
        trailingIcon: Icon(
          PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
          size: 16,
          color: AppColors.white,
        ),
      ),
    );
  }
}

class _GradientThumb extends StatelessWidget {
  final List<Color> colors;
  const _GradientThumb({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
    );
  }
}
