import '../../core/utils/parse.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String profileImage;
  final String role; // display only. Authorization uses custom claims.
  final String accountStatus;
  final int createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.address = '',
    this.profileImage = '',
    this.role = 'customer',
    this.accountStatus = 'active',
    this.createdAt = 0,
  });

  bool get isDisabled => accountStatus == 'disabled';

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
        uid: uid,
        name: toStr(m['name'], 'Shopora User'),
        email: toStr(m['email']),
        phone: toStr(m['phone']),
        address: toStr(m['address']),
        profileImage: toStr(m['profileImage']),
        role: toStr(m['role'], 'customer'),
        accountStatus: toStr(m['accountStatus'], 'active'),
        createdAt: toInt(m['createdAt']),
      );
}
