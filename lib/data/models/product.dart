import '../../core/utils/parse.dart';

class Product {
  final String id;
  final String sellerId;
  final String storeName;
  final String name;
  final String description;
  final double price;
  final String category;
  final String imageUrl;
  final int stock;
  final String status; 
  final bool isActive;
  final String rejectionReason;
  final int createdAt;
  final int updatedAt;
  final int ratingSum;
  final int ratingCount;

  const Product({
    required this.id,
    required this.sellerId,
    required this.storeName,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrl,
    required this.stock,
    required this.status,
    required this.isActive,
    this.rejectionReason = '',
    this.createdAt = 0,
    this.updatedAt = 0,
    this.ratingSum = 0,
    this.ratingCount = 0,
  });

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';

  /// Only approved + active products are shown to customers.
  bool get isVisible => isApproved && isActive;
  bool get inStock => stock > 0;
  bool get hasRating => ratingCount > 0;
  double get rating => ratingCount == 0 ? 0 : ratingSum / ratingCount;

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
        id: id,
        sellerId: toStr(m['sellerId']),
        storeName: toStr(m['storeName'], 'Shopora Store'),
        name: toStr(m['name']),
        description: toStr(m['description']),
        price: toDouble(m['price']),
        category: toStr(m['category'], 'Other'),
        imageUrl: toStr(m['imageUrl']),
        stock: toInt(m['stock']),
        status: toStr(m['status'], 'pending'),
        isActive: m['isActive'] == null ? true : m['isActive'] == true,
        rejectionReason: toStr(m['rejectionReason']),
        createdAt: toInt(m['createdAt']),
        updatedAt: toInt(m['updatedAt']),
        ratingSum: toInt(m['ratingSum']),
        ratingCount: toInt(m['ratingCount']),
      );
}
