import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/product.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

/// Seller product data and compressed images stored in Realtime Database.
class SellerProductController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final RxList<Product> products = <Product>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    final query = _db.ref('products').orderByChild('sellerId').equalTo(_uid);
    _sub = query.onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      final list = map.entries
          .map((e) => Product.fromMap(e.key, asMap(e.value)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      products.assignAll(list);
      isLoading.value = false;
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  // ------------------------------------------------------------ statistics
  int get totalProducts => products.length;
  int get activeProducts =>
      products.where((p) => p.isApproved && p.isActive).length;
  int get pendingApproval => products.where((p) => p.isPending).length;
  List<Product> get lowStock => products
      .where((p) => p.stock <= AppConstants.lowStockThreshold)
      .toList();

  // --------------------------------------------------------------- actions
  Future<bool> add({
    required String name,
    required String description,
    required double price,
    required String category,
    required int stock,
    required PickedImage image,
  }) async {
    try {
      isSaving.value = true;
      if (image.bytes.length > 500 * 1024) {
        Ui.error('Image is too large for Realtime Database. Pick a smaller image.');
        return false;
      }
      final seller = await _db.get('sellers/$_uid');
      if (seller.isEmpty || seller['status'] != 'approved') {
        Ui.error('Your seller account is not approved yet.');
        return false;
      }
      final ref = _db.ref('products').push();
      await ref.set({
        'name': name.trim(),
        'description': description.trim(),
        'price': price,
        'category': category,
        'stock': stock,
        'imageUrl': image.dataUri,
        'sellerId': _uid,
        'storeName': seller['storeName'] ?? 'My Store',
        'status': 'pending',
        'isActive': true,
        'rejectionReason': '',
        'ratingSum': 0,
        'ratingCount': 0,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Product submitted for admin approval.');
      return true;
    } catch (_) {
      Ui.error('Could not save the product and image. Please try again.');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> edit({
    required Product product,
    required String name,
    required String description,
    required double price,
    required String category,
    required int stock,
    PickedImage? newImage,
  }) async {
    try {
      isSaving.value = true;
      var url = product.imageUrl;
      if (newImage != null) {
        if (newImage.bytes.length > 500 * 1024) {
          Ui.error('Image is too large for Realtime Database. Pick a smaller image.');
          return false;
        }
        url = newImage.dataUri;
      }
      await _db.ref('products/${product.id}').update({
        'name': name.trim(),
        'description': description.trim(),
        'price': price,
        'category': category,
        'stock': stock,
        'imageUrl': url,
        'status': 'pending',
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Product updated.');
      return true;
    } catch (_) {
      Ui.error('Could not save the product. Please try again.');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> setActive(Product product, bool active) async {
    try {
      await _db.update('products/${product.id}', {
        'isActive': active,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (_) {
      Ui.error('Could not update the product.');
    }
  }

  Future<void> updateStock(Product product, int stock) async {
    try {
      await _db.update('products/${product.id}', {
        'stock': stock,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Stock updated.');
    } catch (_) {
      Ui.error('Could not update stock.');
    }
  }

  Future<void> delete(Product product) async {
    final ok = await Ui.confirm(
      title: 'Delete product',
      message: 'Delete "${product.name}"? This cannot be undone.',
      confirmText: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await _db.remove('products/${product.id}');
      Ui.success('Product deleted.');
    } catch (_) {
      Ui.error('Could not delete the product.');
    }
  }
}
