import '../../core/utils/parse.dart';

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final String orderId;
  final bool isRead;
  final int createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.orderId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) =>
      AppNotification(
        id: id,
        title: toStr(m['title']),
        message: toStr(m['message']),
        type: toStr(m['type'], 'general'),
        orderId: toStr(m['orderId']),
        isRead: m['isRead'] == true,
        createdAt: toInt(m['createdAt']),
      );
}

class Review {
  final String id;
  final String customerName;
  final int rating;
  final String comment;
  final int createdAt;

  const Review({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromMap(String id, Map<String, dynamic> m) => Review(
        id: id,
        customerName: toStr(m['customerName'], 'Customer'),
        rating: toInt(m['rating']),
        comment: toStr(m['comment']),
        createdAt: toInt(m['createdAt']),
      );
}
