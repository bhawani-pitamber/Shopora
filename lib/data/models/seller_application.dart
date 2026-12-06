import '../../core/utils/parse.dart';

class SellerApplication {
  final String uid;
  final String fullName;
  final String email;
  final String storeName;
  final String description;
  final String phone;
  final String address;
  final String logoUrl;
  final String status; // pending | approved | rejected
  final String rejectionReason;
  final int createdAt;
  final int updatedAt;

  const SellerApplication({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.storeName,
    required this.description,
    required this.phone,
    required this.address,
    required this.logoUrl,
    required this.status,
    required this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory SellerApplication.fromMap(String uid, Map<String, dynamic> m) =>
      SellerApplication(
        uid: uid,
        fullName: toStr(m['fullName'], toStr(m['name'])),
        email: toStr(m['email']),
        storeName: toStr(m['storeName']),
        description: toStr(m['description']),
        phone: toStr(m['phone']),
        address: toStr(m['address']),
        logoUrl: toStr(m['logoUrl']),
        status: toStr(m['status'], 'pending'),
        rejectionReason: toStr(m['rejectionReason']),
        createdAt: toInt(m['createdAt']),
        updatedAt: toInt(m['updatedAt']),
      );
}

/// Approved store profile (`sellers/{uid}`).
class SellerProfile {
  final String uid;
  final String storeName;
  final String description;
  final String phone;
  final String address;
  final String logoUrl;
  final String email;
  final String status; // approved | suspended

  const SellerProfile({
    required this.uid,
    required this.storeName,
    required this.description,
    required this.phone,
    required this.address,
    required this.logoUrl,
    required this.email,
    required this.status,
  });

  bool get isActive => status == 'approved';

  factory SellerProfile.fromMap(String uid, Map<String, dynamic> m) =>
      SellerProfile(
        uid: uid,
        storeName: toStr(m['storeName'], 'My Store'),
        description: toStr(m['description']),
        phone: toStr(m['phone']),
        address: toStr(m['address']),
        logoUrl: toStr(m['logoUrl']),
        email: toStr(m['email']),
        status: toStr(m['status'], 'approved'),
      );
}
