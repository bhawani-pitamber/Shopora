abstract class AppRoutes {
  AppRoutes._();

  // Auth
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';

  // Role home screens
  static const customerHome = '/customer-home';
  static const sellerDashboard = '/seller-dashboard';
  static const adminDashboard = '/admin-dashboard';

  /// Home route for a role resolved from the verified token claims.
  static String homeForRole(String role) {
    switch (role.toLowerCase()) {
      case 'seller':
        return sellerDashboard;
      case 'admin':
        return adminDashboard;
      default:
        return customerHome;
    }
  }
}
