/// App-wide constants.
///
/// IMPORTANT: [deliveryFee] and [freeDeliveryThreshold] must match the values
/// in `functions/index.js` (the server is the source of truth for order totals;
/// these are only used to preview the total in the cart/checkout screens).
class AppConstants {
  AppConstants._();

  static const String currency = 'Rs.';
  static const double deliveryFee = 150;
  static const double freeDeliveryThreshold = 5000;
  static const int lowStockThreshold = 5;

  /// Region where Cloud Functions are deployed (default is us-central1).
  static const String functionsRegion = 'us-central1';

  static const List<String> categories = [
    'Electronics',
    'Fashion',
    'Beauty',
    'Home & Furniture',
    'Food & Grocery',
    'Sports',
    'Books',
    'Toys',
    'Other',
  ];

  static const List<String> orderStatuses = [
    'pending',
    'confirmed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  static double deliveryFeeFor(double subtotal) {
    if (subtotal <= 0) return 0;
    return subtotal >= freeDeliveryThreshold ? 0 : deliveryFee;
  }
}
