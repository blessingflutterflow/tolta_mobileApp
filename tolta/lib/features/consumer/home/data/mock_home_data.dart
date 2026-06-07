import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _img(String id, {int w = 600}) =>
    'https://images.unsplash.com/photo-$id?w=$w&q=75&auto=format&fit=crop';

// ─── Models ───────────────────────────────────────────────────────────────────

class MockCategory {
  final String name;
  final IconData icon;
  const MockCategory({required this.name, required this.icon});
}

class MockStore {
  final String? id;  // vendorId — set for real Firestore vendors
  final String name;
  final String type;
  final double rating;
  final String distance;
  final String deliveryTime;
  final double minOrder;
  final bool isOpen;
  final List<Color> gradient;
  final String? imageUrl;

  const MockStore({
    this.id,
    required this.name,
    required this.type,
    required this.rating,
    required this.distance,
    required this.deliveryTime,
    required this.minOrder,
    required this.isOpen,
    required this.gradient,
    this.imageUrl,
  });
}

class MockProduct {
  final String name;
  final double price;
  final String unit;
  final List<Color> gradient;
  final String? imageUrl;
  final String? vendorId; // set when product comes from a real Firestore vendor

  const MockProduct({
    required this.name,
    required this.price,
    required this.unit,
    required this.gradient,
    this.imageUrl,
    this.vendorId,
  });
}

class MockBulkDeal {
  final String name;
  final double unitPrice;
  final double bulkPrice;
  final int bulkQty;
  final List<Color> gradient;
  const MockBulkDeal({
    required this.name,
    required this.unitPrice,
    required this.bulkPrice,
    required this.bulkQty,
    required this.gradient,
  });
}

class MockPromoBanner {
  final String eyebrow;
  final String title;
  final String cta;
  final Color bgColor;
  final Color textColor;
  const MockPromoBanner({
    required this.eyebrow,
    required this.title,
    required this.cta,
    required this.bgColor,
    required this.textColor,
  });
}

// ─── Data ─────────────────────────────────────────────────────────────────────

class MockHomeData {
  static final categories = [
    MockCategory(name: 'Produce',   icon: PhosphorIcons.carrot(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Dairy',     icon: PhosphorIcons.drop(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Beverages', icon: PhosphorIcons.flask(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Grains',    icon: PhosphorIcons.grains(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Household', icon: PhosphorIcons.broom(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Snacks',    icon: PhosphorIcons.cookie(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Frozen',    icon: PhosphorIcons.snowflake(PhosphorIconsStyle.fill)),
    MockCategory(name: 'Personal',  icon: PhosphorIcons.firstAid(PhosphorIconsStyle.fill)),
  ];

  // ── Nearby Stores ────────────────────────────────────────────────────────────
  static final nearbyStores = [
    MockStore(
      name: "Mama Thembi's",
      type: 'General Grocery',
      rating: 4.8, distance: '0.4 km', deliveryTime: '20–30 min', minOrder: 50,
      isOpen: true,
      gradient: const [Color(0xFF1B4332), Color(0xFF2D6A4F)],
      imageUrl: _img('1542838132-92c53300491e'),
    ),
    MockStore(
      name: 'Khumalo Spaza',
      type: 'Spaza Shop',
      rating: 4.5, distance: '0.9 km', deliveryTime: '35–45 min', minOrder: 30,
      isOpen: true,
      gradient: const [Color(0xFF03045E), Color(0xFF023E8A)],
      imageUrl: _img('1488459716781-31db52582fe9'),
    ),
    MockStore(
      name: 'Fresh Corner',
      type: 'Grocery & Produce',
      rating: 4.9, distance: '1.2 km', deliveryTime: '25–35 min', minOrder: 80,
      isOpen: true,
      gradient: const [Color(0xFF7B2D00), Color(0xFFD4511B)],
      imageUrl: _img('1567306226416-28f0efdc88ce'),
    ),
    MockStore(
      name: "Ntombi's Wholesale",
      type: 'Bulk & Wholesale',
      rating: 4.6, distance: '1.8 km', deliveryTime: '40–50 min', minOrder: 150,
      isOpen: false,
      gradient: const [Color(0xFF1A1A2E), Color(0xFF16213E)],
      imageUrl: _img('1578985545062-69928b1d9587'),
    ),
    MockStore(
      name: 'Vuyo\'s General',
      type: 'General Store',
      rating: 4.4, distance: '2.1 km', deliveryTime: '30–40 min', minOrder: 40,
      isOpen: true,
      gradient: const [Color(0xFF4A1942), Color(0xFF6B2D5E)],
      imageUrl: _img('1604719312566-8912e9227c6a'),
    ),
  ];

  // ── Spaza Shops ──────────────────────────────────────────────────────────────
  static final spazaShops = [
    MockStore(
      name: 'Corner Quick Shop',
      type: 'Spaza Shop',
      rating: 4.6, distance: '0.3 km', deliveryTime: '15–25 min', minOrder: 25,
      isOpen: true,
      gradient: const [Color(0xFF7F5539), Color(0xFF9C6644)],
      imageUrl: _img('1556742049-0cfed4f6a45d'),
    ),
    MockStore(
      name: "Sipho's Tuck Shop",
      type: 'Tuck Shop',
      rating: 4.3, distance: '0.7 km', deliveryTime: '25–35 min', minOrder: 20,
      isOpen: true,
      gradient: const [Color(0xFF184E77), Color(0xFF1E6091)],
      imageUrl: _img('1610832958506-aa56368176cf'),
    ),
    MockStore(
      name: "MaMpho's Corner",
      type: 'Spaza Shop',
      rating: 4.7, distance: '1.1 km', deliveryTime: '30–40 min', minOrder: 30,
      isOpen: true,
      gradient: const [Color(0xFF370617), Color(0xFF6A040F)],
      imageUrl: _img('1472851294608-062f824d29cc'),
    ),
    MockStore(
      name: 'Nkosi & Sons',
      type: 'Family Spaza',
      rating: 4.4, distance: '1.3 km', deliveryTime: '35–45 min', minOrder: 25,
      isOpen: true,
      gradient: const [Color(0xFF0A2342), Color(0xFF0D3B6E)],
      imageUrl: _img('1534483509719-3feaee7c30da'),
    ),
    MockStore(
      name: "Lucky's Spaza",
      type: 'Tuck Shop',
      rating: 4.5, distance: '1.5 km', deliveryTime: '35–45 min', minOrder: 20,
      isOpen: false,
      gradient: const [Color(0xFF2D6A4F), Color(0xFF40916C)],
      imageUrl: _img('1436491865332-7a61a109cc05'),
    ),
    MockStore(
      name: 'Township Essentials',
      type: 'Spaza Shop',
      rating: 4.2, distance: '1.9 km', deliveryTime: '40–50 min', minOrder: 30,
      isOpen: true,
      gradient: const [Color(0xFF3D0B6B), Color(0xFF5E1499)],
      imageUrl: _img('1571996422119-58bde92b6248'),
    ),
  ];

  // ── Wholesale Suppliers ──────────────────────────────────────────────────────
  static final wholesaleSuppliers = [
    MockStore(
      name: 'Metro Wholesale',
      type: 'Wholesale Depot',
      rating: 4.8, distance: '3.2 km', deliveryTime: '50–60 min', minOrder: 250,
      isOpen: true,
      gradient: const [Color(0xFF212529), Color(0xFF343A40)],
      imageUrl: _img('1600585154526-990dced4db3d'),
    ),
    MockStore(
      name: 'Bafana Bulk Supplies',
      type: 'Bulk Distributor',
      rating: 4.6, distance: '4.1 km', deliveryTime: '55–65 min', minOrder: 300,
      isOpen: true,
      gradient: const [Color(0xFF003049), Color(0xFF023E8A)],
      imageUrl: _img('1552674605-db5fecabfe68'),
    ),
    MockStore(
      name: 'SA Food Distributors',
      type: 'Food Wholesaler',
      rating: 4.9, distance: '5.0 km', deliveryTime: '60–75 min', minOrder: 500,
      isOpen: true,
      gradient: const [Color(0xFF1B2A1B), Color(0xFF2D4A2D)],
      imageUrl: _img('1578985545062-69928b1d9587'),
    ),
    MockStore(
      name: 'Mzansi Bulk Traders',
      type: 'Wholesale & Bulk',
      rating: 4.5, distance: '6.3 km', deliveryTime: '70–90 min', minOrder: 200,
      isOpen: true,
      gradient: const [Color(0xFF4A1942), Color(0xFF6D2C68)],
      imageUrl: _img('1578916171728-46686eac8d58'),
    ),
    MockStore(
      name: 'Crown Depot',
      type: 'Cash & Carry',
      rating: 4.7, distance: '7.1 km', deliveryTime: '75–90 min', minOrder: 350,
      isOpen: false,
      gradient: const [Color(0xFF3A0CA3), Color(0xFF4361EE)],
      imageUrl: _img('1604719312566-8912e9227c6a'),
    ),
  ];

  // ── Fresh Produce ────────────────────────────────────────────────────────────
  static final freshProduceMarkets = [
    MockStore(
      name: 'Green Basket Farms',
      type: 'Fresh Produce',
      rating: 4.9, distance: '2.1 km', deliveryTime: '35–45 min', minOrder: 60,
      isOpen: true,
      gradient: const [Color(0xFF2D6A4F), Color(0xFF52B788)],
      imageUrl: _img('1487530811176-3780de880c2d'),
    ),
    MockStore(
      name: 'Soweto Fresh Market',
      type: 'Fruit & Veg',
      rating: 4.7, distance: '2.8 km', deliveryTime: '40–50 min', minOrder: 80,
      isOpen: true,
      gradient: const [Color(0xFF386641), Color(0xFF6A994E)],
      imageUrl: _img('1488459716781-31db52582fe9'),
    ),
    MockStore(
      name: 'Ubuntu Organic',
      type: 'Organic Produce',
      rating: 4.8, distance: '3.5 km', deliveryTime: '45–55 min', minOrder: 100,
      isOpen: true,
      gradient: const [Color(0xFF1B4332), Color(0xFF081C15)],
      imageUrl: _img('1567306226416-28f0efdc88ce'),
    ),
    MockStore(
      name: 'Khulani Produce',
      type: 'Farm Fresh',
      rating: 4.6, distance: '4.2 km', deliveryTime: '50–60 min', minOrder: 75,
      isOpen: true,
      gradient: const [Color(0xFF344E41), Color(0xFF588157)],
      imageUrl: _img('1436491865332-7a61a109cc05'),
    ),
    MockStore(
      name: 'Phila Fresh Farms',
      type: 'Seasonal Produce',
      rating: 4.5, distance: '4.9 km', deliveryTime: '55–65 min', minOrder: 90,
      isOpen: false,
      gradient: const [Color(0xFF606C38), Color(0xFF283618)],
      imageUrl: _img('1534483509719-3feaee7c30da'),
    ),
  ];

  // backward-compat alias
  static List<MockStore> get stores => nearbyStores;

  // ── Products ─────────────────────────────────────────────────────────────────
  static final products = [
    MockProduct(
      name: 'White Bread', price: 14.99, unit: '700g',
      gradient: const [Color(0xFFC9A84C), Color(0xFF8B6914)],
      imageUrl: _img('1509440159596-0249088772ff', w: 400),
    ),
    MockProduct(
      name: 'Full Cream Milk', price: 32.99, unit: '2 L',
      gradient: const [Color(0xFF0077B6), Color(0xFF023E8A)],
      imageUrl: _img('1550583724-aa280d8b6b33', w: 400),
    ),
    MockProduct(
      name: 'Sunflower Oil', price: 28.99, unit: '750 ml',
      gradient: const [Color(0xFFE07A1F), Color(0xFFA84B05)],
      imageUrl: _img('1474979352452-8c2d35986a33', w: 400),
    ),
    MockProduct(
      name: 'Maize Meal', price: 55.99, unit: '5 kg',
      gradient: const [Color(0xFFB5830A), Color(0xFF7A5606)],
      imageUrl: _img('1568254183919-78a4f43a2877', w: 400),
    ),
    MockProduct(
      name: 'Washing Powder', price: 45.99, unit: '1 kg',
      gradient: const [Color(0xFF2D6A4F), Color(0xFF1B4332)],
      imageUrl: _img('1585421514738-01798e348b17', w: 400),
    ),
    MockProduct(
      name: 'Eggs', price: 49.99, unit: '30 pack',
      gradient: const [Color(0xFFAA4A04), Color(0xFF7B3102)],
      imageUrl: _img('1569288052389-dac9b01ac769', w: 400),
    ),
  ];

  // ── Promo banners ────────────────────────────────────────────────────────────
  static const promoBanners = [
    MockPromoBanner(
      eyebrow: 'WELCOME OFFER',
      title: '20% off your\nfirst order',
      cta: 'Shop now',
      bgColor: Color(0xFF000000),
      textColor: Color(0xFFFFFFFF),
    ),
    MockPromoBanner(
      eyebrow: 'FREE DELIVERY',
      title: 'On orders\nover R350',
      cta: 'Learn more',
      bgColor: Color(0xFFFFD230),
      textColor: Color(0xFF000000),
    ),
    MockPromoBanner(
      eyebrow: 'THIS WEEK',
      title: 'Support your\nlocal traders',
      cta: 'Browse stores',
      bgColor: Color(0xFF1B4332),
      textColor: Color(0xFFFFFFFF),
    ),
  ];

  // ── Bulk deals (kept for trader mode, Phase 7) ───────────────────────────────
  static const bulkDeals = [
    MockBulkDeal(
      name: 'White Bread', unitPrice: 14.99, bulkPrice: 11.99, bulkQty: 12,
      gradient: [Color(0xFFC9A84C), Color(0xFF8B6914)],
    ),
    MockBulkDeal(
      name: 'Sunflower Oil', unitPrice: 28.99, bulkPrice: 22.99, bulkQty: 6,
      gradient: [Color(0xFFE07A1F), Color(0xFFA84B05)],
    ),
    MockBulkDeal(
      name: 'Full Cream Milk', unitPrice: 32.99, bulkPrice: 27.99, bulkQty: 6,
      gradient: [Color(0xFF0077B6), Color(0xFF023E8A)],
    ),
  ];
}
