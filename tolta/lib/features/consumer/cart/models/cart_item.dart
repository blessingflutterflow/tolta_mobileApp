import '../../home/data/mock_home_data.dart';

class CartItem {
  final MockProduct product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);

  double get total => product.price * quantity;
}
