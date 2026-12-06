import 'product.dart';

class CartItem {
  final String productId;
  final int quantity;

  /// Null when the product was deleted or is no longer visible.
  final Product? product;

  const CartItem({
    required this.productId,
    required this.quantity,
    this.product,
  });

  bool get isAvailable => product != null && product!.isVisible && product!.inStock;
  double get lineTotal => (product?.price ?? 0) * quantity;

  CartItem copyWith({int? quantity, Product? product}) => CartItem(
        productId: productId,
        quantity: quantity ?? this.quantity,
        product: product ?? this.product,
      );
}
