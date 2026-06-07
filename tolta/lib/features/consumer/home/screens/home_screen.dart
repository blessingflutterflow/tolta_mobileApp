import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../vendor/models/vendor_model.dart';
import '../data/mock_home_data.dart';
import '../providers/home_provider.dart';
import '../widgets/category_section.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/promo_carousel.dart';
import '../widgets/section_header.dart';
import '../widgets/store_card.dart';
import '../widgets/trader_banner.dart';

// ─── Category → store type keywords mapping ───────────────────────────────────

bool _vendorMatchesCategory(MockStore store, String category) {
  final type = store.type.toLowerCase();
  switch (category) {
    case 'Produce':
      return type.contains('produce') || type.contains('farm') ||
          type.contains('fruit') || type.contains('veg') || type.contains('organic');
    case 'Grains':
      return type.contains('general') || type.contains('grocery') ||
          type.contains('wholesale') || type.contains('bulk') || type.contains('spaza');
    case 'Beverages':
      return type.contains('general') || type.contains('grocery') || type.contains('spaza');
    case 'Household':
      return type.contains('general') || type.contains('wholesale') ||
          type.contains('cash') || type.contains('bulk');
    case 'Snacks':
      return type.contains('spaza') || type.contains('tuck') ||
          type.contains('corner') || type.contains('general');
    case 'Frozen':
      return type.contains('wholesale') || type.contains('general') || type.contains('grocery');
    case 'Personal':
      return type.contains('wholesale') || type.contains('general') || type.contains('pharmacy');
    default:
      return true;
  }
}

List<MockStore> _applyFilter(List<MockStore> stores, int categoryIdx) {
  if (categoryIdx == 0) return stores;
  final catName = MockHomeData.categories[categoryIdx].name;
  return stores.where((s) => _vendorMatchesCategory(s, catName)).toList();
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
    FcmService.init();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vendorsAsync   = ref.watch(geoSortedVendorsProvider);
    final realVendors    = vendorsAsync.valueOrNull ?? [];
    final selectedCatIdx = ref.watch(selectedCategoryProvider);


    // Apply category filter to all sections
    final filteredReal      = _applyFilter(realVendors.map(_vendorToMock).toList(), selectedCatIdx);
    final filteredNearby    = _applyFilter(MockHomeData.nearbyStores,        selectedCatIdx);
    final filteredSpaza     = _applyFilter(MockHomeData.spazaShops,          selectedCatIdx);
    final filteredWholesale = _applyFilter(MockHomeData.wholesaleSuppliers,  selectedCatIdx);
    final filteredProduce   = _applyFilter(MockHomeData.freshProduceMarkets, selectedCatIdx);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: HomeTopBar().animate().fadeIn(duration: 300.ms),
            ),
            SliverToBoxAdapter(
              child: HomeSearchBar().animate(delay: 50.ms).fadeIn(duration: 300.ms),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
            SliverToBoxAdapter(
              child: TraderModeBanner()
                  .animate(delay: 80.ms).fadeIn(duration: 300.ms).slideY(begin: 0.08, end: 0),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            SliverToBoxAdapter(
              child: PromoCarousel().animate(delay: 110.ms).fadeIn(duration: 300.ms),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

            // Categories
            SliverToBoxAdapter(
              child: SectionHeader(title: 'Categories')
                  .animate(delay: 140.ms).fadeIn(duration: 300.ms),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverToBoxAdapter(
              child: const CategorySection().animate(delay: 160.ms).fadeIn(duration: 300.ms),
            ),

            // Live Firestore vendors (geo-sorted)
            if (filteredReal.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(title: 'Near You')
                    .animate(delay: 180.ms).fadeIn(duration: 300.ms),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              SliverToBoxAdapter(
                child: StoreCardRow(stores: filteredReal)
                    .animate(delay: 200.ms).fadeIn(duration: 300.ms),
              ),
            ],

            // Mock sections (filtered by category)
            if (filteredNearby.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(title: 'Nearby Stores')
                    .animate(delay: 220.ms).fadeIn(duration: 300.ms),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              SliverToBoxAdapter(
                child: StoreCardRow(stores: filteredNearby)
                    .animate(delay: 240.ms).fadeIn(duration: 300.ms),
              ),
            ],

            if (filteredSpaza.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(title: 'Spaza Shops')
                    .animate(delay: 260.ms).fadeIn(duration: 300.ms),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              SliverToBoxAdapter(
                child: StoreCardRow(stores: filteredSpaza)
                    .animate(delay: 280.ms).fadeIn(duration: 300.ms),
              ),
            ],

            if (filteredWholesale.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(title: 'Wholesale Suppliers')
                    .animate(delay: 300.ms).fadeIn(duration: 300.ms),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              SliverToBoxAdapter(
                child: StoreCardRow(stores: filteredWholesale)
                    .animate(delay: 320.ms).fadeIn(duration: 300.ms),
              ),
            ],

            if (filteredProduce.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(title: 'Fresh Produce Markets')
                    .animate(delay: 340.ms).fadeIn(duration: 300.ms),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              SliverToBoxAdapter(
                child: StoreCardRow(stores: filteredProduce)
                    .animate(delay: 360.ms).fadeIn(duration: 300.ms),
              ),
            ],

            // Empty state when category filter returns nothing
            if (selectedCatIdx != 0 &&
                filteredReal.isEmpty && filteredNearby.isEmpty &&
                filteredSpaza.isEmpty && filteredWholesale.isEmpty && filteredProduce.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxxl),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(MockHomeData.categories[selectedCatIdx].icon, size: 40, color: AppColors.muted),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'No ${MockHomeData.categories[selectedCatIdx].name} vendors nearby',
                          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
          ],
        ),
      ),
    );
  }
}

MockStore _vendorToMock(VendorModel v) => MockStore(
  id: v.id,
  name: v.storeName,
  type: v.storeType,
  rating: 4.5,
  distance: v.distanceLabel.isNotEmpty ? v.distanceLabel : 'Nearby',
  deliveryTime: v.deliveryTime,
  minOrder: v.minOrder,
  isOpen: v.isOpen,
  gradient: const [Color(0xFF1B4332), Color(0xFF2D6A4F)],
  imageUrl: v.imageUrl,
);
