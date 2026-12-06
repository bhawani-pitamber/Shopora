import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../data/models/app_notification.dart';
import '../../../data/models/product.dart';
import '../../../data/services/database_service.dart';
import '../../../core/utils/parse.dart';

enum PriceSort { none, lowToHigh, highToLow }

/// Live catalog of approved products + search / filter / sort state.
class CatalogController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final RxList<Product> allProducts = <Product>[].obs;
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;

  final RxString searchQuery = ''.obs;
  final RxString selectedCategory = 'All'.obs;
  final Rx<PriceSort> sort = PriceSort.none.obs;

  StreamSubscription<DatabaseEvent>? _sub;

  @override
  void onInit() {
    super.onInit();
    // Rules only allow reading products with status == approved.
    final query = _db.ref('products').orderByChild('status').equalTo('approved');
    _sub = query.onValue.listen(
      (event) {
        final map = asMap(event.snapshot.value);
        final list = map.entries
            .map((e) => Product.fromMap(e.key, asMap(e.value)))
            .where((p) => p.isVisible)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        allProducts.assignAll(list);
        isLoading.value = false;
        error.value = '';
      },
      onError: (e) {
        isLoading.value = false;
        error.value = 'Could not load products. Pull to retry.';
      },
    );
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Product? byId(String id) {
    for (final p in allProducts) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Search + category + sort applied.
  List<Product> get filtered {
    final q = searchQuery.value.trim().toLowerCase();
    var list = allProducts.where((p) {
      final matchesCategory =
          selectedCategory.value == 'All' || p.category == selectedCategory.value;
      final matchesSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.storeName.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
    switch (sort.value) {
      case PriceSort.lowToHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case PriceSort.highToLow:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case PriceSort.none:
        break;
    }
    return list;
  }

  bool get isFiltering =>
      searchQuery.value.trim().isNotEmpty ||
      selectedCategory.value != 'All' ||
      sort.value != PriceSort.none;

  /// Best rated products (falls back to newest when nothing is rated yet).
  List<Product> get featured {
    final rated = allProducts.where((p) => p.hasRating).toList()
      ..sort((a, b) {
        final c = b.rating.compareTo(a.rating);
        return c != 0 ? c : b.ratingCount.compareTo(a.ratingCount);
      });
    if (rated.isNotEmpty) return rated.take(8).toList();
    return allProducts.take(8).toList();
  }

  List<Product> get latest => allProducts.take(10).toList();

  Future<List<Review>> loadReviews(String productId) async {
    final data = await _db.get('reviews/$productId');
    final list = data.entries
        .map((e) => Review.fromMap(e.key, asMap(e.value)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void clearFilters() {
    searchQuery.value = '';
    selectedCategory.value = 'All';
    sort.value = PriceSort.none;
  }
}
