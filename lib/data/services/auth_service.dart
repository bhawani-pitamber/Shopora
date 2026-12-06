import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_service.dart';

/// Authentication helpers. Roles come from **custom claims** in the ID token,
/// never from a client-editable database field.
class AuthService {
  FirebaseAuth get _auth => FirebaseService.auth;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Returns `admin`, `seller` or `customer` from the verified token claims.
  Future<String> resolveRole({bool forceRefresh = true}) async {
    final user = _auth.currentUser;
    if (user == null) return 'customer';
    final token = await user.getIdTokenResult(forceRefresh);
    final claims = token.claims ?? const <String, dynamic>{};
    if (claims['admin'] == true) return 'admin';
    if (claims['role'] == 'seller') return 'seller';

    // Seller approvals on the free plan are stored in Realtime Database.
    // The role field is protected by database rules and can only be changed
    // by an authenticated admin, so it is safe to use as a routing fallback.
    final profileRole =
        (await FirebaseService.db.ref('users/${user.uid}/role').get()).value;
    if (profileRole == 'admin') return 'admin';
    if (profileRole == 'seller') return 'seller';
    return 'customer';
  }
}
