import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
import '../../../vendor/models/vendor_model.dart';
import '../../../vendor/products/models/product_model.dart';
import '../../home/data/mock_home_data.dart';
import '../../home/providers/home_provider.dart';

// ─── All active products provider ────────────────────────────────────────────

final _allProductsProvider = StreamProvider<List<Product>>((ref) {
  return FirebaseFirestore.instance
      .collection('products')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((s) {
        final result = <Product>[];
        for (final d in s.docs) {
          try { result.add(Product.fromFirestore(d)); } catch (_) {}
        }
        return result;
      });
});

// ─── Result models ────────────────────────────────────────────────────────────

class _VendorResult {
  final VendorModel vendor;
  final bool nameMatch;
  final int productMatches;
  const _VendorResult(this.vendor, {this.nameMatch = false, this.productMatches = 0});
}

class _ProductResult {
  final Product product;
  final String vendorName;
  final String vendorId;
  const _ProductResult(this.product, {required this.vendorName, required this.vendorId});
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  final _ctrl   = TextEditingController();
  final _focus  = FocusNode();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = v.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ── Search logic ────────────────────────────────────────────────────────────

  ({List<_VendorResult> vendors, List<_ProductResult> products}) _search(
    List<VendorModel> allVendors,
    List<Product> allProducts,
  ) {
    if (_query.isEmpty) return (vendors: [], products: []);

    // Build vendor name map for product results
    final vendorMap = {for (final v in allVendors) v.id: v};

    // Products matching query
    final matchingProducts = allProducts
        .where((p) => p.name.toLowerCase().contains(_query) ||
                      p.category.toLowerCase().contains(_query))
        .toList();

    // Products grouped by vendorId (how many match per vendor)
    final productsByVendor = <String, int>{};
    for (final p in matchingProducts) {
      productsByVendor[p.vendorId] = (productsByVendor[p.vendorId] ?? 0) + 1;
    }

    // Vendor results: name match OR has matching products
    final vendorResultMap = <String, _VendorResult>{};
    for (final v in allVendors) {
      final nameMatch = v.storeName.toLowerCase().contains(_query) ||
                        v.storeType.toLowerCase().contains(_query);
      final prodMatch = productsByVendor[v.id] ?? 0;
      if (nameMatch || prodMatch > 0) {
        vendorResultMap[v.id] = _VendorResult(v, nameMatch: nameMatch, productMatches: prodMatch);
      }
    }

    // Sort: name matches first, then by product match count
    final vendorResults = vendorResultMap.values.toList()
      ..sort((a, b) {
        if (a.nameMatch && !b.nameMatch) return -1;
        if (!a.nameMatch && b.nameMatch) return 1;
        return b.productMatches.compareTo(a.productMatches);
      });

    // Product results with vendor info (deduplicated, max 8)
    final productResults = matchingProducts.take(8).map((p) {
      final v = vendorMap[p.vendorId];
      return _ProductResult(p, vendorName: v?.storeName ?? 'Unknown store', vendorId: p.vendorId);
    }).toList();

    return (vendors: vendorResults, products: productResults);
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  void _goToVendor(VendorModel vendor) {
    final mock = MockStore(
      id: vendor.id,
      name: vendor.storeName,
      type: vendor.storeType,
      rating: 4.5,
      distance: vendor.distanceLabel.isNotEmpty ? vendor.distanceLabel : '—',
      deliveryTime: vendor.deliveryTime,
      minOrder: vendor.minOrder,
      isOpen: vendor.isOpen,
      gradient: const [Color(0xFF1B4332), Color(0xFF2D6A4F)],
      imageUrl: vendor.imageUrl,
    );
    context.push(AppRoutes.storeProfilePath(vendor.storeName.toLowerCase().replaceAll(' ', '-').replaceAll("'", '')), extra: mock);
  }

  @override
  Widget build(BuildContext context) {
    final allVendors  = ref.watch(activeVendorsProvider).valueOrNull ?? [];
    final allProducts = ref.watch(_allProductsProvider).valueOrNull ?? [];
    final results     = _search(allVendors, allProducts);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── Search bar ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.pillBr,
                        border: Border.all(color: AppColors.divider),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      child: Row(
                        children: [
                          Icon(PhosphorIcons.magnifyingGlass(), size: 18, color: AppColors.muted),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              focusNode: _focus,
                              onChanged: _onChanged,
                              style: AppTypography.bodyMedium,
                              decoration: InputDecoration(
                                hintText: 'Search stores, products…',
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
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () { _ctrl.clear(); setState(() => _query = ''); },
                              child: Icon(PhosphorIcons.x(PhosphorIconsStyle.bold), size: 16, color: AppColors.muted),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Text('Cancel', style: AppTypography.labelMedium.copyWith(color: AppColors.muted)),
                  ),
                ],
              ),
            ),

            // ── Results ────────────────────────────────────────────────────
            Expanded(
              child: _query.isEmpty
                  ? _EmptySearch()
                  : results.vendors.isEmpty && results.products.isEmpty
                      ? _NoResults(query: _query)
                      : ListView(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                          children: [
                            // Stores section
                            if (results.vendors.isNotEmpty) ...[
                              _SectionHeader(
                                title: 'Stores',
                                subtitle: '${results.vendors.length} found',
                              ),
                              ...results.vendors.asMap().entries.map((e) =>
                                _VendorCard(
                                  result: e.value,
                                  onTap: () => _goToVendor(e.value.vendor),
                                ).animate(delay: Duration(milliseconds: e.key * 60))
                                 .fadeIn(duration: 250.ms)
                                 .slideY(begin: 0.05, end: 0),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],

                            // Products section
                            if (results.products.isNotEmpty) ...[
                              _SectionHeader(
                                title: 'Products',
                                subtitle: '${results.products.length} found across stores',
                              ),
                              ...results.products.asMap().entries.map((e) =>
                                _ProductTile(
                                  result: e.value,
                                  onTap: () {
                                    // Navigate to the vendor store
                                    final vendor = (ref.read(activeVendorsProvider).valueOrNull ?? [])
                                        .where((v) => v.id == e.value.vendorId)
                                        .firstOrNull;
                                    if (vendor != null) _goToVendor(vendor);
                                  },
                                ).animate(delay: Duration(milliseconds: (results.vendors.length + e.key) * 60))
                                 .fadeIn(duration: 250.ms),
                              ),
                            ],
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Vendor result card ───────────────────────────────────────────────────────

class _VendorCard extends StatelessWidget {
  final _VendorResult result;
  final VoidCallback onTap;
  const _VendorCard({required this.result, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final v = result.vendor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.lgBr,
          border: Border.all(color: AppColors.divider),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          children: [
            // Store thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(AppRadius.lg)),
              child: SizedBox(
                width: 80, height: 80,
                child: v.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: v.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(color: AppColors.surface),
                        errorWidget: (_, _, _) => Container(color: AppColors.surface),
                      )
                    : Container(
                        color: AppColors.dark,
                        alignment: Alignment.center,
                        child: Text(
                          v.storeName.isNotEmpty ? v.storeName[0].toUpperCase() : 'S',
                          style: AppTypography.headingMedium.copyWith(color: AppColors.primary),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(v.storeName, style: AppTypography.labelLarge, overflow: TextOverflow.ellipsis),
                        ),
                        ToltaStatusBadge(
                          label: v.isOpen ? 'Open' : 'Closed',
                          variant: v.isOpen ? ToltaBadgeVariant.success : ToltaBadgeVariant.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(v.storeType, style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (result.productMatches > 0) ...[
                          Icon(PhosphorIcons.package(PhosphorIconsStyle.fill), size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            '${result.productMatches} item${result.productMatches > 1 ? 's' : ''} match',
                            style: AppTypography.caption.copyWith(color: AppColors.primary, letterSpacing: 0),
                          ),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        if (v.distanceLabel.isNotEmpty) ...[
                          Icon(PhosphorIcons.mapPin(), size: 11, color: AppColors.muted),
                          const SizedBox(width: 3),
                          Text(v.distanceLabel, style: AppTypography.caption.copyWith(letterSpacing: 0)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Icon(PhosphorIcons.arrowRight(), size: 16, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Product result tile ──────────────────────────────────────────────────────

class _ProductTile extends StatelessWidget {
  final _ProductResult result;
  final VoidCallback onTap;
  const _ProductTile({required this.result, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = result.product;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  // Thumbnail
                  ClipRRect(
                    borderRadius: AppRadius.smBr,
                    child: SizedBox(
                      width: 52, height: 52,
                      child: p.imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: p.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(color: AppColors.surface),
                              errorWidget: (_, _, _) => Container(color: AppColors.surface),
                            )
                          : Container(
                              decoration: const BoxDecoration(color: AppColors.surface),
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: AppTypography.labelMedium),
                        const SizedBox(height: 2),
                        Text(p.unit, style: AppTypography.bodySmall.copyWith(color: AppColors.muted, letterSpacing: 0)),
                        const SizedBox(height: 5),
                        // "At store name" chip
                        GestureDetector(
                          onTap: onTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadius.pillBr,
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(PhosphorIcons.storefront(PhosphorIconsStyle.fill), size: 11, color: AppColors.muted),
                                const SizedBox(width: 4),
                                Text(
                                  result.vendorName,
                                  style: AppTypography.caption.copyWith(letterSpacing: 0),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(width: 3),
                                Icon(PhosphorIcons.arrowRight(), size: 10, color: AppColors.muted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Price
                  Text(
                    p.hasVariants ? 'From R${p.lowestPrice.toStringAsFixed(2)}' : 'R${p.price.toStringAsFixed(2)}',
                    style: AppTypography.priceText.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, indent: 68),
          ],
        ),
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.md),
      child: Row(
        children: [
          Text(title, style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
          const SizedBox(width: AppSpacing.sm),
          Text(subtitle, style: AppTypography.bodySmall.copyWith(color: AppColors.muted, letterSpacing: 0)),
        ],
      ),
    );
  }
}

// ─── Empty / no results ───────────────────────────────────────────────────────

class _EmptySearch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(PhosphorIcons.magnifyingGlass(), size: 48, color: AppColors.divider),
          const SizedBox(height: AppSpacing.lg),
          Text('Search for stores or groceries', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted)),
          const SizedBox(height: AppSpacing.sm),
          Text('e.g. "bread", "spaza", "fresh produce"', style: AppTypography.caption),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  const _NoResults({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIcons.smileyMeh(PhosphorIconsStyle.fill), size: 48, color: AppColors.divider),
            const SizedBox(height: AppSpacing.lg),
            Text('No results for "$query"', style: AppTypography.headingSmall),
            const SizedBox(height: AppSpacing.sm),
            Text('Try a different search — store name, product or category.', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
