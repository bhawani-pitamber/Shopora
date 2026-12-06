import 'package:flutter/animation.dart';
import 'package:get/get.dart';

import 'app_routes.dart';
import '../../modules/auth/views/splash_screen.dart';
import '../../modules/auth/views/login_screen.dart';
import '../../modules/auth/views/signup_screen.dart';
import '../../modules/customer/views/customer_home_screen.dart';
import '../../modules/seller/views/seller_dashboard.dart';
import '../../modules/admin/views/admin_dashboard.dart';
import '../bindings/role_bindings.dart';

class AppPages {
  AppPages._();

  // Shared motion values so every screen feels consistent.
  static const _duration = Duration(milliseconds: 350);
  static const _curve = Curves.easeOutCubic;

  static final pages = <GetPage>[
    // Splash: gentle fade, since it's the first thing users see.
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      transition: Transition.fadeIn,
      transitionDuration: _duration,
      curve: _curve,
    ),

    // Auth flow: soft fade between login and signup.
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      transition: Transition.fadeIn,
      transitionDuration: _duration,
      curve: _curve,
    ),
    GetPage(
      name: AppRoutes.signup,
      page: () => const SignupScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: _duration,
      curve: _curve,
    ),

    // Role home screens: fade, since these are entry points after login.
    GetPage(
      name: AppRoutes.customerHome,
      binding: CustomerBinding(),
      page: () => const CustomerHomeScreen(),
      transition: Transition.fadeIn,
      transitionDuration: _duration,
      curve: _curve,
    ),
    GetPage(
      name: AppRoutes.sellerDashboard,
      binding: SellerBinding(),
      page: () => const SellerDashboard(),
      transition: Transition.fadeIn,
      transitionDuration: _duration,
      curve: _curve,
    ),
    GetPage(
      name: AppRoutes.adminDashboard,
      binding: AdminBinding(),
      page: () => const AdminDashboard(),
      transition: Transition.fadeIn,
      transitionDuration: _duration,
      curve: _curve,
    ),
  ];
}
