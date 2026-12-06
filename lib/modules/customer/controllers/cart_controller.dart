import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/cart_item.dart';
import '../../../data/models/product.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';
import 'catalog_controller.dart';

/// Cart stored in Realtime Database (`carts/{uid}`), so it survives logout.
class CartController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();
  final CatalogController _catalog = Get.find<CatalogController>();

  final RxMap<String, int> _quantities = <String, int>{}.obs;
  final RxMap<String, Product> _extraProducts = <String, Product>{}.obs;
  final RxList<CartItem> items = <CartItem>[].obs;
  final RxBool isLoading = true.obs;

  StreamSubscription<DatabaseEvent>? _sub;
  final Set<String> _fetching = {};

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('carts/$_uid').onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      _quantities.assignAll({
        for (final e in map.entries)
          e.key: toInt(asMap(e.value)['quantity'], 1),
      });
      isLoading.value = false;
      _rebuild();
    }, onError: (_) => isLoading.value = false);

    // Re-join cart rows with fresh product data whenever either side changes.
    ever(_catalog.allProducts, (_) => _rebuild());
    ever(_extraProducts, (_) => _rebuild());
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  void _rebuild() {
    final list = <CartItem>[];
    for (final e in _quantities.entries) {
      final product = _catalog.byId(e.key) ?? _extraProducts[e.key];
      if (product == null) _fetchMissing(e.key);
      list.add(CartItem(productId: e.key, quantity: e.value, product: product));
    }
    items.assignAll(list);
  }

  /// A product in the cart may not be in the catalog (deactivated / deleted).
  Future<void> _fetchMissing(String productId) async {
    if (_fetching.contains(productId)) return;
    _fetching.add(productId);
    try {
      final data = await _db.get('products/$productId');
      if (data.isNotEmpty) {
        _extraProducts[productId] = Product.fromMap(productId, data);
      }
    } catch (_) {
      // Not readable -> stays "unavailable".
    }
  }

  // --------------------------------------------------------------- totals
  List<CartItem> get availableItems =>
      items.where((i) => i.isAvailable).toList();

  int get totalItems => availableItems.fold(0, (s, i) => s + i.quantity);
  int get badgeCount => items.fold(0, (s, i) => s + i.quantity);

  double get subtotal => availableItems.fold(0.0, (s, i) => s + i.lineTotal);
  double get deliveryFee => AppConstants.deliveryFeeFor(subtotal);
  double get total => subtotal + deliveryFee;

  int quantityOf(String productId) => _quantities[productId] ?? 0;

  // -------------------------------------------------------------- actions
  Future<bool> add(Product product, {int quantity = 1, bool silent = false}) async {
    if (!product.isVisible || !product.inStock) {
      Ui.error('This product is currently unavailable.');
      return false;
    }
    final current = quantityOf(product.id);
    final wanted = current + quantity;
    if (wanted > product.stock) {
      Ui.error(
        current > 0
            ? 'Only ${product.stock} in stock (you already have $current in your cart).'
            : 'Only ${product.stock} in stock.',
        title: 'Not enough stock',
      );
      return false;
    }
    try {
      await _db.set('carts/$_uid/${product.id}', {'quantity': wanted});
      if (!silent) Ui.success('${product.name} added to cart.', title: 'Added');
      return true;
    } catch (e) {
      Ui.error('Could not update your cart. Please try again.');
      return false;
    }
  }

  Future<void> increase(CartItem item) async {
    final p = item.product;
    if (p == null) return;
    if (item.quantity + 1 > p.stock) {
      Ui.error('Only ${p.stock} available in stock.', title: 'Stock limit');
      return;
    }
    await _db.set('carts/$_uid/${item.productId}', {'quantity': item.quantity + 1});
  }

  Future<void> decrease(CartItem item) async {
    if (item.quantity <= 1) return remove(item);
    await _db.set('carts/$_uid/${item.productId}', {'quantity': item.quantity - 1});
  }

  Future<void> remove(CartItem item) => _db.remove('carts/$_uid/${item.productId}');

  Future<void> clear() => _db.remove('carts/$_uid');
}
