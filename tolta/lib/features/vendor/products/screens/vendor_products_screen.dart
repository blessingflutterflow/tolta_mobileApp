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
import '../../../../shared/widgets/tolta_badge.dart';
import '../models/product_model.dart';
import '../providers/vendor_products_provider.dart';

class VendorProductsScreen extends ConsumerStatefulWidget {
  const VendorProductsScreen({super.key});

  @override
  ConsumerState<VendorProductsScreen> createState() =>
      _VendorProductsScreenState();
}

class _VendorProductsScreenState extends ConsumerState<VendorProductsScreen> {
  int _filter = 0; // 0=All, 1=Active, 2=Inactive
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Product> _filtered(List<Product> all) {
    var list = all;
    if (_filter == 1) list = list.where((p) => p.isActive).toList();
    if (_filter == 2) list = list.where((p) => !p.isActive).toList();
    if (_query.isNotEmpty) {
      list = list
          .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
          .toList();
    }
    return list;
  }

  Future<void> _confirmDelete(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete ${product.name}?', style: AppTypography.headingSmall),
        content: Text(
          'This cannot be undone.',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true) await ProductService.deleteProduct(product.id);
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(vendorProductsProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'My Products',
        variant: ToltaAppBarVariant.light,
        showBack: false,
        actions: [
          GestureDetector(
            onTap: () => context.push(AppRoutes.vendorProductAdd),
            child: Container(
              margin: const EdgeInsets.only(right: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.dark,
                borderRadius: AppRadius.pillBr,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(PhosphorIcons.plus(PhosphorIconsStyle.bold), size: 13, color: AppColors.white),
                  const SizedBox(width: 5),
                  Text('Add', style: AppTypography.labelMedium.copyWith(color: AppColors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (products) {
          final filtered = _filtered(products);
          return Column(
            children: [
              // Search
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 0),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.pillBr,
                    border: Border.all(color: AppColors.divider),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    children: [
                      Icon(PhosphorIcons.magnifyingGlass(), size: 16, color: AppColors.muted),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: AppTypography.bodyMedium,
                          decoration: InputDecoration(
                            hintText: 'Search products…',
                            hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            fillColor: Colors.transparent,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Filter chips
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: AppSpacing.screenPaddingH,
                  child: Row(
                    children: ['All', 'Active', 'Inactive'].asMap().entries.map((e) {
                      final selected = _filter == e.key;
                      final count = e.key == 0
                          ? products.length
                          : e.key == 1
                              ? products.where((p) => p.isActive).length
                              : products.where((p) => !p.isActive).length;
                      return Padding(
                        padding: EdgeInsets.only(right: e.key < 2 ? AppSpacing.sm : 0),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = e.key),
                          child: AnimatedContainer(
                            duration: 200.ms,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.dark : AppColors.white,
                              borderRadius: AppRadius.pillBr,
                              border: Border.all(color: selected ? AppColors.dark : AppColors.divider, width: 1.5),
                            ),
                            child: Text(
                              '${ e.value} ($count)',
                              style: AppTypography.chipLabel.copyWith(
                                color: selected ? AppColors.white : AppColors.dark,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              // Products list
              Expanded(
                child: filtered.isEmpty
                    ? _EmptyProducts(onAdd: () => context.push(AppRoutes.vendorProductAdd))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, indent: AppSpacing.xl),
                        itemBuilder: (context, i) => _ProductTile(
                          product: filtered[i],
                          onEdit: () => context.push(AppRoutes.vendorProductAdd, extra: filtered[i]),
                          onDelete: () => _confirmDelete(filtered[i]),
                          onToggle: () => ProductService.toggleActive(filtered[i].id, filtered[i].isActive),
                        ).animate(delay: Duration(milliseconds: i * 40)).fadeIn(duration: 250.ms),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyProducts({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.pillBr),
            child: Icon(PhosphorIcons.package(), size: 30, color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('No products yet', style: AppTypography.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          Text('Add your first product to start selling.', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted)),
          const SizedBox(height: AppSpacing.xxl),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(color: AppColors.dark, borderRadius: AppRadius.pillBr),
              child: Text('Add Product', style: AppTypography.buttonText.copyWith(color: AppColors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const _ProductTile({
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(product.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        color: AppColors.error,
        child: Icon(PhosphorIcons.trash(PhosphorIconsStyle.fill), color: AppColors.white),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false; // let delete handle it
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: AppRadius.smBr,
              child: SizedBox(
                width: 58, height: 58,
                child: product.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => _GradientBox(),
                        errorWidget: (_, _, _) => _GradientBox(),
                      )
                    : _GradientBox(),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: AppTypography.labelMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${product.unit}  ·  R${product.price.toStringAsFixed(2)}',
                    style: AppTypography.bodySmall.copyWith(letterSpacing: 0),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ToltaStatusBadge(
                        label: product.stock > 0 ? '${product.stock} in stock' : 'Out of stock',
                        variant: product.stock > 0 ? ToltaBadgeVariant.success : ToltaBadgeVariant.error,
                      ),
                      if (product.hasVariants) ...[
                        const SizedBox(width: AppSpacing.sm),
                        ToltaStatusBadge(label: '${product.variants.length} variants', variant: ToltaBadgeVariant.info),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: onToggle,
                  child: Icon(
                    product.isActive
                        ? PhosphorIcons.toggleRight(PhosphorIconsStyle.fill)
                        : PhosphorIcons.toggleLeft(PhosphorIconsStyle.fill),
                    size: 30,
                    color: product.isActive ? AppColors.success : AppColors.muted,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GestureDetector(
                  onTap: onEdit,
                  child: Icon(PhosphorIcons.pencilSimple(), size: 18, color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GradientBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.surface, AppColors.divider],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
