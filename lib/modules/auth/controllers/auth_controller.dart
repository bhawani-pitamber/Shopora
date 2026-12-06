import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/utils/ui.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final DatabaseService _db = Get.find<DatabaseService>();
  FirebaseAuth get _auth => FirebaseService.auth;

  final RxBool isLoading = false.obs;
  final RxString role = 'customer'.obs;

  User? get currentUser => _auth.currentUser;

  // ---------------------------------------------------------------- signup
  Future<bool> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      isLoading.value = true;
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('User account could not be created.');

      await user.updateDisplayName(name.trim());

      // Role is always "customer" here. The database rules reject anything else,
      // and real authorization comes from custom claims set by the backend.
      await _db.set('users/${user.uid}', {
        'uid': user.uid,
        'name': name.trim(),
        'email': email.trim(),
        'phone': '',
        'address': '',
        'profileImage': '',
        'role': 'customer',
        'accountStatus': 'active',
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });

      await user.sendEmailVerification();
      await _auth.signOut();

      Ui.success('Account created! Please verify your email, then log in.');
      return true;
    } on FirebaseAuthException catch (e) {
      Ui.error(e.message ?? 'Unable to create account.', title: 'Signup failed');
      return false;
    } catch (e) {
      Ui.error('$e');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // ----------------------------------------------------------------- login
  Future<bool> login({required String email, required String password}) async {
    try {
      isLoading.value = true;
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.reload();

      final user = _auth.currentUser;
      if (user == null || !user.emailVerified) {
        await user?.sendEmailVerification().catchError((_) {});
        await _auth.signOut();
        Ui.error(
          'Please verify your email before logging in. We sent you a new link.',
          title: 'Email not verified',
        );
        return false;
      }

      await _ensureProfile(user);
      return true;
    } on FirebaseAuthException catch (e) {
      final msg = e.code == 'user-disabled'
          ? 'This account has been disabled. Contact support.'
          : (e.message ?? 'Invalid credentials.');
      Ui.error(msg, title: 'Login failed');
      return false;
    } catch (e) {
      Ui.error('$e');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Creates the profile node if it is missing (e.g. account made in console).
  Future<void> _ensureProfile(User user) async {
    final exists = await _db.exists('users/${user.uid}');
    if (exists) return;
    final r = await _authService.resolveRole();
    if (r != 'customer') return; // admins/sellers get profiles from the backend
    await _db.set('users/${user.uid}', {
      'uid': user.uid,
      'name': user.displayName ?? 'Shopora User',
      'email': user.email ?? '',
      'phone': '',
      'address': '',
      'profileImage': '',
      'role': 'customer',
      'accountStatus': 'active',
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });
  }

  // ------------------------------------------------------- password / mail
  Future<void> resetPassword(String email) async {
    try {
      isLoading.value = true;
      await _auth.sendPasswordResetEmail(email: email.trim());
      Ui.success('Password reset link sent to your email.');
    } on FirebaseAuthException catch (e) {
      Ui.error(e.message ?? 'Unable to send reset email.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
      Ui.success('Verification email sent again.');
    } catch (_) {
      Ui.error('Could not send verification email.');
    }
  }

  // ------------------------------------------------------------ navigation
  /// Used by the splash screen: restores the saved session if there is one.
  Future<void> routeFromSplash() async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }
    try {
      await goHome();
    } catch (_) {
      await _auth.signOut(); // e.g. account disabled / token revoked
      Get.offAllNamed(AppRoutes.login);
    }
  }

  /// Reads the verified role from the token and opens the matching home.
  Future<void> goHome() async {
    final r = await _authService.resolveRole(forceRefresh: true);
    role.value = r;
    Get.offAllNamed(AppRoutes.homeForRole(r));
  }

  Future<void> logout() async {
    final ok = await Ui.confirm(
      title: 'Log out',
      message: 'Are you sure you want to log out?',
      confirmText: 'Log out',
      destructive: true,
    );
    if (!ok) return;
    await _auth.signOut();
    Get.offAllNamed(AppRoutes.login);
  }
}
