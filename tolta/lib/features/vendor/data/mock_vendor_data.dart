import 'package:flutter/material.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _img(String id, {int w = 400}) =>
    'https://images.unsplash.com/photo-$id?w=$w&q=75&auto=format&fit=crop';

// ─── Models ───────────────────────────────────────────────────────────────────

class VendorProduct {
  final String id;
  final String name;
  final String category;
  final String unit;
  final double price;
  final int stock;
  final bool isActive;
  final List<Color> gradient;
  final String? imageUrl;

  const VendorProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.price,
    required this.stock,
    required this.isActive,
    required this.gradient,
    this.imageUrl,
  });
}

enum VendorOrderStatus { newOrder, preparing, ready, delivered, cancelled }

class VendorOrderItem {
  final String name;
  final int quantity;
  final double price;

  const VendorOrderItem({
    required this.name,
    required this.quantity,
    required this.price,
  });

  double get total => price * quantity;
}

class VendorOrder {
  final String id;
  final String orderNumber;
  final String customerName;
  final String deliveryAddress;
  final List<VendorOrderItem> items;
  final double deliveryFee;
  final VendorOrderStatus status;
  final DateTime placedAt;

  const VendorOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.deliveryAddress,
    required this.items,
    required this.deliveryFee,
    required this.status,
    required this.placedAt,
  });

  double get subtotal => items.fold(0.0, (s, i) => s + i.total);
  double get total => subtotal + deliveryFee;

  String get statusLabel {
    switch (status) {
      case VendorOrderStatus.newOrder:   return 'New';
      case VendorOrderStatus.preparing:  return 'Preparing';
      case VendorOrderStatus.ready:      return 'Ready';
      case VendorOrderStatus.delivered:  return 'Delivered';
      case VendorOrderStatus.cancelled:  return 'Cancelled';
    }
  }

  String get itemsSummary {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first.name;
    if (items.length == 2) return '${items.first.name}, ${items[1].name}';
    return '${items.first.name}, ${items[1].name}  +${items.length - 2} more';
  }

  String relativeTime() {
    final diff = DateTime.now().difference(placedAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24)   return '${diff.inHours} hr ago';
    return '${diff.inDays} days ago';
  }
}

// ─── Data ─────────────────────────────────────────────────────────────────────

class MockVendorData {
  static final products = [
    VendorProduct(
      id: 'p1', name: 'White Bread', category: 'Grains', unit: '700g',
      price: 14.99, stock: 45, isActive: true,
      gradient: const [Color(0xFFC9A84C), Color(0xFF8B6914)],
      imageUrl: _img('1509440159596-0249088772ff'),
    ),
    VendorProduct(
      id: 'p2', name: 'Full Cream Milk', category: 'Dairy', unit: '2 L',
      price: 32.99, stock: 23, isActive: true,
      gradient: const [Color(0xFF0077B6), Color(0xFF023E8A)],
      imageUrl: _img('1550583724-aa280d8b6b33'),
    ),
    VendorProduct(
      id: 'p3', name: 'Sunflower Oil', category: 'Grains', unit: '750 ml',
      price: 28.99, stock: 18, isActive: true,
      gradient: const [Color(0xFFE07A1F), Color(0xFFA84B05)],
      imageUrl: _img('1474979352452-8c2d35986a33'),
    ),
    VendorProduct(
      id: 'p4', name: 'Maize Meal', category: 'Grains', unit: '5 kg',
      price: 55.99, stock: 12, isActive: true,
      gradient: const [Color(0xFFB5830A), Color(0xFF7A5606)],
      imageUrl: _img('1568254183919-78a4f43a2877'),
    ),
    VendorProduct(
      id: 'p5', name: 'Eggs', category: 'Dairy', unit: '30 pack',
      price: 49.99, stock: 8, isActive: true,
      gradient: const [Color(0xFFAA4A04), Color(0xFF7B3102)],
      imageUrl: _img('1569288052389-dac9b01ac769'),
    ),
    VendorProduct(
      id: 'p6', name: 'Washing Powder', category: 'Household', unit: '1 kg',
      price: 45.99, stock: 0, isActive: false,
      gradient: const [Color(0xFF2D6A4F), Color(0xFF1B4332)],
      imageUrl: _img('1585421514738-01798e348b17'),
    ),
    VendorProduct(
      id: 'p7', name: 'White Sugar', category: 'Grains', unit: '2 kg',
      price: 29.99, stock: 30, isActive: true,
      gradient: const [Color(0xFFF8F0DC), Color(0xFFE8D5A0)],
      imageUrl: _img('1558618666-fcd25c85cd64'),
    ),
    VendorProduct(
      id: 'p8', name: 'Long Grain Rice', category: 'Grains', unit: '2 kg',
      price: 35.99, stock: 20, isActive: true,
      gradient: const [Color(0xFFF5F5DC), Color(0xFFD4C59A)],
      imageUrl: _img('1586201375761-83865001e31c'),
    ),
    VendorProduct(
      id: 'p9', name: 'Cooking Oil', category: 'Grains', unit: '2 L',
      price: 45.99, stock: 15, isActive: true,
      gradient: const [Color(0xFFD4A017), Color(0xFF9A7212)],
      imageUrl: _img('1474979352452-8c2d35986a33'),
    ),
    VendorProduct(
      id: 'p10', name: 'Tinned Tomatoes', category: 'Produce', unit: '410g',
      price: 12.99, stock: 40, isActive: true,
      gradient: const [Color(0xFFC1121F), Color(0xFF780000)],
      imageUrl: _img('1547592166-23ac88b71533'),
    ),
  ];

  static final orders = [
    VendorOrder(
      id: 'vo1', orderNumber: 'TB-9182',
      customerName: 'Nomsa Dlamini',
      deliveryAddress: '14 Moema St, Meadowlands',
      items: const [
        VendorOrderItem(name: 'White Bread', quantity: 3, price: 14.99),
        VendorOrderItem(name: 'Full Cream Milk', quantity: 2, price: 32.99),
      ],
      deliveryFee: 25.0,
      status: VendorOrderStatus.newOrder,
      placedAt: DateTime(2026, 5, 18, 10, 55),
    ),
    VendorOrder(
      id: 'vo2', orderNumber: 'TB-7641',
      customerName: 'Thabo Mokoena',
      deliveryAddress: '88 Vilakazi St, Orlando West',
      items: const [
        VendorOrderItem(name: 'Maize Meal', quantity: 1, price: 55.99),
        VendorOrderItem(name: 'Sunflower Oil', quantity: 1, price: 28.99),
      ],
      deliveryFee: 25.0,
      status: VendorOrderStatus.preparing,
      placedAt: DateTime(2026, 5, 18, 10, 42),
    ),
    VendorOrder(
      id: 'vo3', orderNumber: 'TB-3847',
      customerName: 'Linda Khumalo',
      deliveryAddress: '5 Phiri Rd, Dobsonville',
      items: const [
        VendorOrderItem(name: 'Eggs', quantity: 2, price: 49.99),
        VendorOrderItem(name: 'White Bread', quantity: 3, price: 14.99),
        VendorOrderItem(name: 'Full Cream Milk', quantity: 1, price: 32.99),
      ],
      deliveryFee: 25.0,
      status: VendorOrderStatus.newOrder,
      placedAt: DateTime(2026, 5, 18, 10, 58),
    ),
    VendorOrder(
      id: 'vo4', orderNumber: 'TB-2156',
      customerName: 'Sipho Nkosi',
      deliveryAddress: '22 Zone 3, Diepkloof',
      items: const [
        VendorOrderItem(name: 'Washing Powder', quantity: 1, price: 45.99),
      ],
      deliveryFee: 25.0,
      status: VendorOrderStatus.ready,
      placedAt: DateTime(2026, 5, 18, 10, 25),
    ),
    VendorOrder(
      id: 'vo5', orderNumber: 'TB-8847',
      customerName: 'Zanele Mthembu',
      deliveryAddress: '9 Tladi Rd, Naledi',
      items: const [
        VendorOrderItem(name: 'Maize Meal', quantity: 2, price: 55.99),
        VendorOrderItem(name: 'Cooking Oil', quantity: 2, price: 45.99),
        VendorOrderItem(name: 'White Sugar', quantity: 1, price: 29.99),
      ],
      deliveryFee: 0.0,
      status: VendorOrderStatus.delivered,
      placedAt: DateTime(2026, 5, 18, 8, 30),
    ),
    VendorOrder(
      id: 'vo6', orderNumber: 'TB-1144',
      customerName: 'Bongani Sithole',
      deliveryAddress: '31 Pimville Zone 6',
      items: const [
        VendorOrderItem(name: 'Long Grain Rice', quantity: 2, price: 35.99),
        VendorOrderItem(name: 'Tinned Tomatoes', quantity: 3, price: 12.99),
      ],
      deliveryFee: 25.0,
      status: VendorOrderStatus.delivered,
      placedAt: DateTime(2026, 5, 18, 7, 15),
    ),
  ];

  static const weeklyEarnings = [240.0, 180.0, 320.0, 150.0, 410.0, 520.0, 380.0];
  static const weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static double get todayEarnings =>
      orders.where((o) => o.status == VendorOrderStatus.delivered).fold(0.0, (s, o) => s + o.total);

  static int get todayOrderCount => orders.length;
  static int get pendingCount => orders.where((o) => o.status == VendorOrderStatus.newOrder).length;
  static int get activeProductCount => products.where((p) => p.isActive).length;
}
