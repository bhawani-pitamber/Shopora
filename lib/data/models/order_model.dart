import '../../core/constants/app_constants.dart';
import '../../core/utils/parse.dart';

class OrderItem {
  final String productId;
  final String sellerId;
  final String name;
  final String imageUrl;
  final double price;
  final int quantity;

  const OrderItem({
    required this.productId,
    required this.sellerId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  double get total => price * quantity;

  factory OrderItem.fromMap(String productId, Map<String, dynamic> m) =>
      OrderItem(
        productId: productId,
        sellerId: toStr(m['sellerId']),
        name: toStr(m['name']),
        imageUrl: toStr(m['imageUrl']),
        price: toDouble(m['price']),
        quantity: toInt(m['quantity']),
      );

  static List<OrderItem> listFrom(Object? raw) {
    final map = asMap(raw);
    return map.entries
        .map((e) => OrderItem.fromMap(e.key, asMap(e.value)))
        .toList();
  }
}

/// One seller's share of a (possibly multi-seller) order.
class SellerPart {
  final String sellerId;
  final String storeName;
  final String status;
  final double subtotal;

  const SellerPart({
    required this.sellerId,
    required this.storeName,
    required this.status,
    required this.subtotal,
  });

  factory SellerPart.fromMap(String id, Map<String, dynamic> m) => SellerPart(
        sellerId: id,
        storeName: toStr(m['storeName'], 'Store'),
        status: toStr(m['status'], 'pending'),
        subtotal: toDouble(m['subtotal']),
      );
}

/// Customer-facing order (one per checkout).
class ShopOrder {
  final String id;
  final String customerId;
  final String customerName;
  final String phone;
  final String address;
  final String notes;
  final List<OrderItem> items;
  final List<SellerPart> sellers;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String paymentMethod;
  final String status;
  final int createdAt;
  final int updatedAt;
  final bool received;
  final bool quoteOnly;
  final int receivedAt;
  final Set<String> reviewed;

  const ShopOrder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.notes,
    required this.items,
    required this.sellers,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.received,
    required this.quoteOnly,
    required this.receivedAt,
    required this.reviewed,
  });

  bool get isDelivered => status == 'delivered';
  bool get canCancel => status == 'pending';
  bool get canConfirmReceipt => isDelivered && !received;
  int get itemCount => items.length;

  factory ShopOrder.fromMap(String id, Map<String, dynamic> m) {
    final sellersMap = asMap(m['sellers']);
    final items = OrderItem.listFrom(m['items']);
    final subtotal = items.fold<double>(0, (sum, item) => sum + item.total);
    final sellerStatuses = sellersMap.values
        .map((value) => toStr(asMap(value)['status'], 'pending'))
        .toList();
    const rank = {
      'pending': 0,
      'confirmed': 1,
      'processing': 2,
      'shipped': 3,
      'delivered': 4,
    };
    final activeStatuses = sellerStatuses.where((status) => status != 'cancelled');
    final orderStatus = sellerStatuses.isEmpty
        ? toStr(m['status'], 'pending')
        : activeStatuses.isEmpty
            ? 'cancelled'
            : activeStatuses.reduce((a, b) => rank[a]! <= rank[b]! ? a : b);
    return ShopOrder(
      id: id,
      customerId: toStr(m['customerId']),
      customerName: toStr(m['customerName']),
      phone: toStr(m['phone']),
      address: toStr(m['deliveryAddress']),
      notes: toStr(m['notes']),
      items: items,
      sellers: sellersMap.entries
          .map((e) => SellerPart(
                sellerId: e.key,
                storeName: toStr(asMap(e.value)['storeName'], 'Store'),
                status: toStr(asMap(e.value)['status'], 'pending'),
                subtotal: items
                    .where((item) => item.sellerId == e.key)
                    .fold<double>(0, (sum, item) => sum + item.total),
              ))
          .toList(),
      subtotal: subtotal,
      deliveryFee: AppConstants.deliveryFeeFor(subtotal),
      total: subtotal + AppConstants.deliveryFeeFor(subtotal),
      paymentMethod: toStr(m['paymentMethod'], 'COD'),
      status: orderStatus,
      createdAt: toInt(m['createdAt']),
      updatedAt: toInt(m['updatedAt']),
      received: m['received'] == true,
      quoteOnly: m['quoteOnly'] == true,
      receivedAt: toInt(m['receivedAt']),
      reviewed: asMap(m['reviewed']).keys.toSet(),
    );
  }
}

/// Seller-facing view of an order: only this seller's items and status.
class SellerOrder {
  final String id;
  final String customerId;
  final String customerName;
  final String phone;
  final String address;
  final String notes;
  final List<OrderItem> items;
  final double total;
  final String status;
  final int createdAt;
  final bool quoteOnly;

  const SellerOrder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.notes,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
    this.quoteOnly = false,
  });

  factory SellerOrder.fromMap(String id, Map<String, dynamic> m) => SellerOrder(
        id: id,
        customerId: toStr(m['customerId']),
        customerName: toStr(m['customerName']),
        phone: toStr(m['phone']),
        address: toStr(m['deliveryAddress']),
        notes: toStr(m['notes']),
        items: OrderItem.listFrom(m['items']),
        total: OrderItem.listFrom(m['items'])
            .fold<double>(0, (sum, item) => sum + item.total),
        status: toStr(m['status'], 'pending'),
        createdAt: toInt(m['createdAt']),
        quoteOnly: m['quoteOnly'] == true,
      );
}
