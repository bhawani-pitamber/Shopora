import 'package:get/get.dart';

import '../../modules/admin/controllers/admin_controller.dart';
import '../../modules/customer/controllers/cart_controller.dart';
import '../../modules/customer/controllers/catalog_controller.dart';
import '../../modules/customer/controllers/customer_order_controller.dart';
import '../../modules/customer/controllers/customer_profile_controller.dart';
import '../../modules/customer/controllers/wishlist_controller.dart';
import '../../modules/notifications/controllers/notification_controller.dart';
import '../../modules/seller/controllers/seller_order_controller.dart';
import '../../modules/seller/controllers/seller_product_controller.dart';
import '../../modules/seller/controllers/seller_profile_controller.dart';

/// Controllers live only while the role's home route is on the stack, so
/// logging out (Get.offAllNamed) cleanly disposes every Firebase listener.
class CustomerBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(CatalogController());
    Get.put(CartController());
    Get.put(WishlistController());
    Get.put(CustomerOrderController());
    Get.put(CustomerProfileController());
    Get.put(NotificationController());
  }
}

class SellerBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SellerProfileController());
    Get.put(SellerProductController());
    Get.put(SellerOrderController());
    Get.put(NotificationController());
  }
}

class AdminBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(AdminController());
    Get.put(NotificationController());
  }
}
