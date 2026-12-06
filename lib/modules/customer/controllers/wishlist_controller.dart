import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/product.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';
import 'cart_controller.dart';
import 'catalog_controller.dart';

class WishlistController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();
  final CatalogController _catalog = Get.find<CatalogController>();

  final RxSet<String> ids = <String>{}.obs;
  final RxBool isLoading = true.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('wishlists/$_uid').onValue.listen((event) {
      ids.assignAll(asMap(event.snapshot.value).keys);
      isLoading.value = false;
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  bool isFavorite(String productId) => ids.contains(productId);

  /// Wishlisted products that are still visible in the catalog.
  List<Product> get products => _catalog.allProducts
      .where((p) => ids.contains(p.id))
      .toList();

  Future<void> toggle(Product product) async {
    try {
      if (isFavorite(product.id)) {
        await _db.remove('wishlists/$_uid/${product.id}');
        Ui.info('Removed from wishlist.', title: 'Wishlist');
      } else {
        await _db.set('wishlists/$_uid/${product.id}', true);
        Ui.success('Added to wishlist.', title: 'Wishlist');
      }
    } catch (_) {
      Ui.error('Could not update your wishlist.');
    }
  }

  Future<void> remove(String productId) => _db.remove('wishlists/$_uid/$productId');

  Future<void> moveToCart(Product product) async {
    final cart = Get.find<CartController>();
    final ok = await cart.add(product);
    if (ok) await remove(product.id);
  }
}
