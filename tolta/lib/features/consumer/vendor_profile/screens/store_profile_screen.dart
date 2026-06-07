import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../cart/providers/cart_provider.dart';
import '../../../vendor/products/models/product_model.dart';
import '../../../vendor/products/providers/vendor_products_provider.dart';
import '../../home/data/mock_home_data.dart';
import '../../product/screens/product_detail_screen.dart';

class StoreProfileScreen extends ConsumerWidget {
  final MockStore store;
  const StoreProfileScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Hero app bar
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.dark,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.15),
                  borderRadius: AppRadius.pillBr,
                ),
                child: Icon(PhosphorIcons.arrowLeft(), color: AppColors.white, size: 20),
              ),
            ),
            actions: [
              GestureDetector(
                onTap: () => context.go(AppRoutes.cart),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40, height: 40,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.15),
                        borderRadius: AppRadius.pillBr,
                      ),
                      child: Icon(PhosphorIcons.shoppingCart(), color: AppColors.white, size: 20),
                    ),
                    if (cartCount > 0)
                      Positioned(
                        top: -2, right: 6,
                        child: ToltaCountBadge(count: cartCount, size: 16),
                      ),
                  ],
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(60, 0, 16, 16),
              title: Text(
                store.name,
                style: AppTypography.labelLarge.copyWith(color: AppColors.white),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Image or gradient
                  store.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: store.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => _HeroGradient(store: store),
                          errorWidget: (_, _, _) => _HeroGradient(store: store),
                        )
                      : _HeroGradient(store: store),
                  // Scrim so title is readable
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                  // Store info at bottom-left
                  Positioned(
                    left: AppSpacing.xl, bottom: AppSpacing.xl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ToltaStatusBadge(
                          label: store.isOpen ? 'Open now' : 'Closed',
                          variant: store.isOpen ? ToltaBadgeVariant.success : ToltaBadgeVariant.muted,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          store.type,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.white.withValues(alpha: 0.8),
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Info chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 0),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _InfoChip(icon: PhosphorIcons.star(PhosphorIconsStyle.fill), label: '${store.rating}', iconColor: AppColors.primary),
                  _InfoChip(icon: PhosphorIcons.clock(PhosphorIconsStyle.fill), label: store.deliveryTime),
                  _InfoChip(icon: PhosphorIcons.mapPin(PhosphorIconsStyle.fill), label: store.distance),
                  _InfoChip(icon: PhosphorIcons.tag(PhosphorIconsStyle.fill), label: 'Min R${store.minOrder.toStringAsFixed(0)}'),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.lg), child: Divider()),
          ),

          // Section header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xl, bottom: AppSpacing.md),
              child: Text('Products', style: AppTypography.sectionTitle),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),

          // Product grid — real Firestore data, falls back to mock if empty
          Builder(builder: (context) {
            final realAsync = ref.watch(vendorStoreProductsProvider(store.id ?? ''));
            final realProducts = realAsync.valueOrNull ?? [];
            final useMock = realProducts.isEmpty;
            final mockProducts = MockHomeData.products;

            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              sliver: useMock
                  ? SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _StoreProductCard(
                          product: mockProducts[i],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProductDetailScreen(product: mockProducts[i]),
                            ),
                          ),
                        ),
                        childCount: mockProducts.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        childAspectRatio: 0.78,
                      ),
                    )
                  : SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _RealProductCard(
                          product: realProducts[i],
                          onTap: () => _showProductSheet(context, ref, realProducts[i]),
                        ),
                        childCount: realProducts.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        childAspectRatio: 0.78,
                      ),
                    ),
            );
          }),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }
}

class _HeroGradient extends StatelessWidget {
  final MockStore store;
  const _HeroGradient({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: store.gradient,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? iconColor;
  const _InfoChip({required this.icon, required this.label, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.pillBr,
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor ?? AppColors.muted),
          const SizedBox(width: 4),
          Text(label, style: AppTypography.caption.copyWith(color: AppColors.dark, letterSpacing: 0)),
        ],
      ),
    );
  }
}

class _StoreProductCard extends ConsumerStatefulWidget {
  final MockProduct product;
  final VoidCallback onTap;
  const _StoreProductCard({required this.product, required this.onTap});

  @override
  ConsumerState<_StoreProductCard> createState() => _StoreProductCardState();
}

class _StoreProductCardState extends ConsumerState<_StoreProductCard> {
  @override
  Widget build(BuildContext context) {
    final inCart = ref.watch(cartProvider).any((i) => i.product.name == widget.product.name);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.lgBr,
          border: Border.all(color: AppColors.divider),
          boxShadow: AppShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: widget.product.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: widget.product.imageUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (_, _) => _ProductGradient(product: widget.product),
                      errorWidget: (_, _, _) => _ProductGradient(product: widget.product),
                    )
                  : _ProductGradient(product: widget.product),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.product.name, style: AppTypography.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('R${widget.product.price.toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 14)),
                        GestureDetector(
                          onTap: () {
                            if (inCart) {
                              ref.read(cartProvider.notifier).remove(widget.product);
                            } else {
                              ref.read(cartProvider.notifier).add(widget.product);
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 30, height: 30,
                            decoration: BoxDecoration(
                              color: inCart ? AppColors.primary : AppColors.dark,
                              borderRadius: AppRadius.smBr,
                            ),
                            child: Icon(
                              inCart ? PhosphorIcons.check(PhosphorIconsStyle.bold) : PhosphorIcons.plus(PhosphorIconsStyle.bold),
                              size: 14,
                              color: inCart ? AppColors.dark : AppColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductGradient extends StatelessWidget {
  final MockProduct product;
  const _ProductGradient({required this.product});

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

// ─── Real product card (Firestore Product) ────────────────────────────────────

class _RealProductCard extends ConsumerWidget {
  final Product product;
  final VoidCallback onTap;
  const _RealProductCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.lgBr,
          border: Border.all(color: AppColors.divider),
          boxShadow: AppShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: product.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: product.imageUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (_, _) => Container(color: AppColors.surface),
                      errorWidget: (_, _, _) => Container(color: AppColors.surface),
                    )
                  : Container(
                      color: AppColors.surface,
                      alignment: Alignment.center,
                      child: Icon(PhosphorIcons.package(), size: 28, color: AppColors.muted),
                    ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(product.name, style: AppTypography.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          product.hasVariants
                              ? 'From R${product.lowestPrice.toStringAsFixed(2)}'
                              : 'R${product.price.toStringAsFixed(2)}',
                          style: AppTypography.priceText.copyWith(fontSize: 13),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            // Bridge Product → MockProduct for cart
                            final mp = MockProduct(
                              name: product.name,
                              price: product.price,
                              unit: product.unit,
                              gradient: const [AppColors.surface, AppColors.divider],
                              imageUrl: product.imageUrl,
                              vendorId: product.vendorId,
                            );
                            final inCart = ref.read(cartProvider).any((i) => i.product.name == mp.name);
                            if (inCart) {
                              ref.read(cartProvider.notifier).remove(mp);
                            } else {
                              ref.read(cartProvider.notifier).add(mp);
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(SnackBar(
                                  content: Text('${product.name} added to cart'),
                                  duration: const Duration(milliseconds: 1200),
                                ));
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                              color: ref.watch(cartProvider).any((i) => i.product.name == product.name)
                                  ? AppColors.primary
                                  : AppColors.dark,
                              borderRadius: AppRadius.smBr,
                            ),
                            child: Icon(
                              ref.watch(cartProvider).any((i) => i.product.name == product.name)
                                  ? PhosphorIcons.check(PhosphorIconsStyle.bold)
                                  : PhosphorIcons.plus(PhosphorIconsStyle.bold),
                              size: 14,
                              color: ref.watch(cartProvider).any((i) => i.product.name == product.name)
                                  ? AppColors.dark
                                  : AppColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Product detail bottom sheet ──────────────────────────────────────────────

void _showProductSheet(BuildContext context, WidgetRef ref, Product product) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, ctrl) => SingleChildScrollView(
        controller: ctrl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.divider, borderRadius: AppRadius.pillBr),
              ),
            ),
            // Image
            if (product.imageUrl != null)
              SizedBox(
                height: 200, width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: product.imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(color: AppColors.surface),
                  errorWidget: (_, _, _) => Container(color: AppColors.surface),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(product.name, style: AppTypography.headingMedium)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.dark, borderRadius: AppRadius.pillBr),
                        child: Text(
                          product.hasVariants ? 'From R${product.lowestPrice.toStringAsFixed(2)}' : 'R${product.price.toStringAsFixed(2)}',
                          style: AppTypography.labelMedium.copyWith(color: AppColors.white),
                        ),
                      ),
                    ],
                  ),
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(product.description, style: AppTypography.bodyMedium.copyWith(color: AppColors.muted, height: 1.6)),
                  ],
                  // Attributes
                  if (product.brand.isNotEmpty || product.dietaryTags.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    if (product.brand.isNotEmpty)
                      _SheetRow(label: 'Brand', value: product.brand),
                    if (product.condition.isNotEmpty)
                      _SheetRow(label: 'Condition', value: product.condition),
                    if (product.origin.isNotEmpty)
                      _SheetRow(label: 'Origin', value: product.origin),
                    if (product.dietaryTags.isNotEmpty)
                      _SheetRow(label: 'Dietary', value: product.dietaryTags),
                  ],
                  // Variants
                  if (product.hasVariants) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Available sizes', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.md),
                    ...product.variants.map((v) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.pillBr),
                            child: Text(v.label, style: AppTypography.labelMedium),
                          ),
                          const Spacer(),
                          Text('R${v.price.toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 15)),
                          const SizedBox(width: AppSpacing.md),
                          Text('${v.stock} left', style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
                        ],
                      ),
                    )),
                  ],
                  // Bulk pricing
                  if (product.hasBulkPricing) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Bulk pricing', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.md),
                    ...product.bulkTiers.map((t) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          Text('Buy ${t.minQty}+', style: AppTypography.bodyMedium),
                          const Spacer(),
                          Text('R${t.pricePerUnit.toStringAsFixed(2)} each', style: AppTypography.labelMedium.copyWith(color: AppColors.success)),
                        ],
                      ),
                    )),
                  ],
                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SheetRow extends StatelessWidget {
  final String label;
  final String value;
  const _SheetRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(label, style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
          const Spacer(),
          Text(value, style: AppTypography.labelMedium),
        ],
      ),
    );
  }
}
