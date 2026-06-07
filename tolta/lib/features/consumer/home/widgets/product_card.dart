import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../cart/providers/cart_provider.dart';
import '../data/mock_home_data.dart';

class ProductCard extends ConsumerWidget {
  final MockProduct product;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCart = ref.watch(cartProvider).any((i) => i.product.name == product.name);

    return GestureDetector(
      onTap: onTap ??
          () => context.push(
                AppRoutes.productDetailPath(
                  product.name.toLowerCase().replaceAll(' ', '-'),
                ),
                extra: product,
              ),
      child: Container(
        width: 148,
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
            // Image
            SizedBox(
              height: 100,
              width: double.infinity,
              child: _ProductImage(product: product),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: AppTypography.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('R${product.price.toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 14)),
                      GestureDetector(
                        onTap: () {
                          if (inCart) {
                            ref.read(cartProvider.notifier).remove(product);
                          } else {
                            ref.read(cartProvider.notifier).add(product);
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
                            color: inCart ? AppColors.primary : AppColors.dark,
                            borderRadius: AppRadius.smBr,
                          ),
                          child: Icon(
                            inCart
                                ? PhosphorIcons.check(PhosphorIconsStyle.bold)
                                : PhosphorIcons.plus(PhosphorIconsStyle.bold),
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
          ],
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  final MockProduct product;
  const _ProductImage({required this.product});

  Widget _gradient() => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: product.gradient,
          ),
        ),
        child: Center(
          child: Text(
            product.unit,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.white.withValues(alpha: 0.7),
              letterSpacing: 0,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (product.imageUrl == null) return _gradient();
    return CachedNetworkImage(
      imageUrl: product.imageUrl!,
      fit: BoxFit.cover,
      placeholder: (_, _) => _gradient(),
      errorWidget: (_, _, _) => _gradient(),
    );
  }
}

class ProductCardRow extends StatelessWidget {
  final List<MockProduct> products;
  const ProductCardRow({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.screenPaddingH,
        itemCount: products.length,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(right: i < products.length - 1 ? AppSpacing.md : 0),
          child: ProductCard(product: products[i]),
        ),
      ),
    );
  }
}
