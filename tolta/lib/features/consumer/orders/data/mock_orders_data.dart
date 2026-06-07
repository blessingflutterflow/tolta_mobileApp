import 'package:flutter/material.dart';

enum OrderStatus {
  placed,
  confirmed,
  preparing,
  driverAssigned,
  onTheWay,
  delivered,
  cancelled,
}

class MockOrderItem {
  final String name;
  final int quantity;
  final double price;
  final List<Color> gradient;

  const MockOrderItem({
    required this.name,
    required this.quantity,
    required this.price,
    required this.gradient,
  });

  double get total => price * quantity;
}

class MockOrder {
  final String id;
  final String orderNumber;
  final String storeName;
  final List<Color> storeGradient;
  final List<MockOrderItem> items;
  final double deliveryFee;
  final OrderStatus status;
  final DateTime placedAt;
  final String deliveryAddress;

  const MockOrder({
    required this.id,
    required this.orderNumber,
    required this.storeName,
    required this.storeGradient,
    required this.items,
    required this.deliveryFee,
    required this.status,
    required this.placedAt,
    required this.deliveryAddress,
  });

  double get subtotal => items.fold(0.0, (s, i) => s + i.total);
  double get total => subtotal + deliveryFee;
  bool get isActive => status != OrderStatus.delivered && status != OrderStatus.cancelled;

  String get statusLabel {
    switch (status) {
      case OrderStatus.placed:        return 'Order Placed';
      case OrderStatus.confirmed:     return 'Confirmed';
      case OrderStatus.preparing:     return 'Preparing';
      case OrderStatus.driverAssigned: return 'Driver Assigned';
      case OrderStatus.onTheWay:      return 'On the Way';
      case OrderStatus.delivered:     return 'Delivered';
      case OrderStatus.cancelled:     return 'Cancelled';
    }
  }

  String get itemsSummary {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first.name;
    if (items.length == 2) return '${items.first.name}, ${items[1].name}';
    return '${items.first.name}, ${items[1].name}  +${items.length - 2} more';
  }
}

class MockOrdersData {
  static final now = DateTime.now();

  static final orders = [
    MockOrder(
      id: 'o1',
      orderNumber: 'TB-2847',
      storeName: "Mama Thembi's",
      storeGradient: const [Color(0xFF1B4332), Color(0xFF2D6A4F)],
      items: const [
        MockOrderItem(
          name: 'White Bread',
          quantity: 2,
          price: 14.99,
          gradient: [Color(0xFFC9A84C), Color(0xFF8B6914)],
        ),
        MockOrderItem(
          name: 'Full Cream Milk',
          quantity: 1,
          price: 32.99,
          gradient: [Color(0xFF0077B6), Color(0xFF023E8A)],
        ),
        MockOrderItem(
          name: 'Eggs',
          quantity: 1,
          price: 49.99,
          gradient: [Color(0xFFAA4A04), Color(0xFF7B3102)],
        ),
      ],
      deliveryFee: 25.0,
      status: OrderStatus.onTheWay,
      placedAt: DateTime.now().subtract(const Duration(minutes: 28)),
      deliveryAddress: '123 Vilakazi Street, Orlando West',
    ),
    MockOrder(
      id: 'o2',
      orderNumber: 'TB-1923',
      storeName: 'Fresh Corner',
      storeGradient: const [Color(0xFF7B2D00), Color(0xFFD4511B)],
      items: const [
        MockOrderItem(
          name: 'Maize Meal',
          quantity: 1,
          price: 55.99,
          gradient: [Color(0xFFB5830A), Color(0xFF7A5606)],
        ),
        MockOrderItem(
          name: 'Sunflower Oil',
          quantity: 2,
          price: 28.99,
          gradient: [Color(0xFFE07A1F), Color(0xFFA84B05)],
        ),
      ],
      deliveryFee: 25.0,
      status: OrderStatus.preparing,
      placedAt: DateTime.now().subtract(const Duration(minutes: 14)),
      deliveryAddress: '123 Vilakazi Street, Orlando West',
    ),
    MockOrder(
      id: 'o3',
      orderNumber: 'TB-8841',
      storeName: 'Khumalo Spaza',
      storeGradient: const [Color(0xFF03045E), Color(0xFF023E8A)],
      items: const [
        MockOrderItem(
          name: 'Washing Powder',
          quantity: 1,
          price: 45.99,
          gradient: [Color(0xFF2D6A4F), Color(0xFF1B4332)],
        ),
        MockOrderItem(
          name: 'White Bread',
          quantity: 3,
          price: 14.99,
          gradient: [Color(0xFFC9A84C), Color(0xFF8B6914)],
        ),
      ],
      deliveryFee: 0.0,
      status: OrderStatus.delivered,
      placedAt: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      deliveryAddress: '123 Vilakazi Street, Orlando West',
    ),
    MockOrder(
      id: 'o4',
      orderNumber: 'TB-5514',
      storeName: "Ntombi's Wholesale",
      storeGradient: const [Color(0xFF1A1A2E), Color(0xFF16213E)],
      items: const [
        MockOrderItem(
          name: 'Maize Meal',
          quantity: 2,
          price: 55.99,
          gradient: [Color(0xFFB5830A), Color(0xFF7A5606)],
        ),
        MockOrderItem(
          name: 'Sunflower Oil',
          quantity: 3,
          price: 28.99,
          gradient: [Color(0xFFE07A1F), Color(0xFFA84B05)],
        ),
        MockOrderItem(
          name: 'Full Cream Milk',
          quantity: 6,
          price: 32.99,
          gradient: [Color(0xFF0077B6), Color(0xFF023E8A)],
        ),
      ],
      deliveryFee: 0.0,
      status: OrderStatus.delivered,
      placedAt: DateTime.now().subtract(const Duration(days: 3, hours: 1)),
      deliveryAddress: '123 Vilakazi Street, Orlando West',
    ),
  ];
}
