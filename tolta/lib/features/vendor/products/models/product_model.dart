import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Sub-models ───────────────────────────────────────────────────────────────

class ProductVariant {
  final String label; // e.g. "500g", "1L", "Family Pack"
  final double price;
  final int stock;

  const ProductVariant({
    required this.label,
    required this.price,
    required this.stock,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'price': price,
        'stock': stock,
      };

  factory ProductVariant.fromMap(Map<String, dynamic> m) => ProductVariant(
        label: m['label'] as String? ?? '',
        price: (m['price'] as num?)?.toDouble() ?? 0.0,
        stock: (m['stock'] as num?)?.toInt() ?? 0,
      );
}

class BulkTier {
  final int minQty;
  final double pricePerUnit;

  const BulkTier({required this.minQty, required this.pricePerUnit});

  Map<String, dynamic> toMap() => {
        'minQty': minQty,
        'pricePerUnit': pricePerUnit,
      };

  factory BulkTier.fromMap(Map<String, dynamic> m) => BulkTier(
        minQty: (m['minQty'] as num?)?.toInt() ?? 0,
        pricePerUnit: (m['pricePerUnit'] as num?)?.toDouble() ?? 0.0,
      );
}

// ─── Product ──────────────────────────────────────────────────────────────────

class Product {
  final String id;
  final String vendorId;
  final String name;
  final String description;
  final String category;
  final String unit;        // base unit: each, kg, g, L, ml, pack
  final double price;       // base price
  final int stock;
  final bool isActive;
  final String? imageUrl;

  // Optional features
  final List<ProductVariant> variants;   // size/weight variants
  final List<BulkTier> bulkTiers;        // bulk pricing tiers
  final Map<String, String> attributes;  // brand, dietary, origin, condition

  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.vendorId,
    required this.name,
    required this.description,
    required this.category,
    required this.unit,
    required this.price,
    required this.stock,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
    this.variants = const [],
    this.bulkTiers = const [],
    this.attributes = const {},
  });

  // ── Firestore ──────────────────────────────────────────────────────────────

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      vendorId: d['vendorId'] as String? ?? '',
      name: d['name'] as String? ?? '',
      description: d['description'] as String? ?? '',
      category: d['category'] as String? ?? '',
      unit: d['unit'] as String? ?? 'each',
      price: (d['price'] as num?)?.toDouble() ?? 0.0,
      stock: (d['stock'] as num?)?.toInt() ?? 0,
      isActive: d['isActive'] as bool? ?? true,
      imageUrl: d['imageUrl'] as String?,
      variants: (d['variants'] as List<dynamic>?)
              ?.map((v) => ProductVariant.fromMap(v as Map<String, dynamic>))
              .toList() ??
          [],
      bulkTiers: (d['bulkTiers'] as List<dynamic>?)
              ?.map((t) => BulkTier.fromMap(t as Map<String, dynamic>))
              .toList() ??
          [],
      attributes: Map<String, String>.from(d['attributes'] as Map? ?? {}),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'vendorId': vendorId,
        'name': name,
        'description': description,
        'category': category,
        'unit': unit,
        'price': price,
        'stock': stock,
        'isActive': isActive,
        'imageUrl': imageUrl,
        'variants': variants.map((v) => v.toMap()).toList(),
        'bulkTiers': bulkTiers.map((t) => t.toMap()).toList(),
        'attributes': attributes,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> toUpdate() => {
        'name': name,
        'description': description,
        'category': category,
        'unit': unit,
        'price': price,
        'stock': stock,
        'isActive': isActive,
        'imageUrl': imageUrl,
        'variants': variants.map((v) => v.toMap()).toList(),
        'bulkTiers': bulkTiers.map((t) => t.toMap()).toList(),
        'attributes': attributes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  // ── Helpers ────────────────────────────────────────────────────────────────

  bool get hasVariants => variants.isNotEmpty;
  bool get hasBulkPricing => bulkTiers.isNotEmpty;
  double get lowestPrice => variants.isEmpty
      ? price
      : variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);

  String get dietaryTags => attributes['dietary'] ?? '';
  String get brand => attributes['brand'] ?? '';
  String get origin => attributes['origin'] ?? '';
  String get condition => attributes['condition'] ?? '';
}

// ─── Constants ────────────────────────────────────────────────────────────────

const kProductCategories = [
  'Produce', 'Dairy', 'Beverages', 'Grains & Staples',
  'Household', 'Snacks', 'Frozen', 'Personal Care',
  'Bakery', 'Meat & Poultry', 'Canned Goods', 'Other',
];

const kProductUnits = [
  'each', 'kg', 'g', 'L', 'ml', 'pack', 'box', 'dozen', 'bag',
];

const kDietaryTags = [
  'Halal', 'Kosher', 'Vegan', 'Vegetarian', 'Gluten-Free', 'Organic',
];

const kProductOrigins = ['Local', 'Imported'];
const kProductConditions = ['Fresh', 'Frozen', 'Dry / Shelf-stable'];
