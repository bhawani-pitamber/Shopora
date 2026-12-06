import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product.dart';
import '../../../data/models/seller_application.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/services/functions_service.dart';

class RankedStat {
  final String label;
  final double value;
  final double secondary;
  const RankedStat(this.label, this.value, [this.secondary = 0]);
}

/// Live data for the whole admin area + privileged actions (via Functions).
class AdminController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();
  final FunctionsService _functions = Get.find<FunctionsService>();

  final RxList<AppUser> users = <AppUser>[].obs;
  final RxList<SellerApplication> applications = <SellerApplication>[].obs;
  final RxList<SellerProfile> sellers = <SellerProfile>[].obs;
  final RxList<Product> products = <Product>[].obs;
  final RxList<ShopOrder> orders = <ShopOrder>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isBusy = false.obs;

  final List<StreamSubscription<DatabaseEvent>> _subs = [];
  int _loaded = 0;

  @override
  void onInit() {
    super.onInit();
    _listen('users', (map) {
      users.assignAll(
        map.entries.map((e) => AppUser.fromMap(e.key, asMap(e.value))).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
    });
    _listen('sellerApplications', (map) {
      applications.assignAll(
        map.entries
            .map((e) => SellerApplication.fromMap(e.key, asMap(e.value)))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
      );
    });
    _listen('sellers', (map) {
      sellers.assignAll(
        map.entries.map((e) => SellerProfile.fromMap(e.key, asMap(e.value))),
      );
    });
    _listen('products', (map) {
      products.assignAll(
        map.entries.map((e) => Product.fromMap(e.key, asMap(e.value))).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
    });
    _listen('orders', (map) {
      orders.assignAll(
        map.entries.map((e) => ShopOrder.fromMap(e.key, asMap(e.value))).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
    });
  }

  void _listen(String path, void Function(Map<String, dynamic>) onData) {
    var first = true;
    void markLoaded() {
      if (first) {
        first = false;
        _loaded++;
        if (_loaded >= 5) isLoading.value = false;
      }
    }

    _subs.add(_db.ref(path).onValue.listen(
      (event) {
        onData(asMap(event.snapshot.value));
        markLoaded();
      },
      onError: (_) => markLoaded(),
    ));
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.onClose();
  }

  // ------------------------------------------------------------- dashboard
  List<AppUser> get customers => users.where((u) => u.role != 'admin').toList();
  int get totalCustomers => customers.length;
  int get approvedSellers => sellers.where((s) => s.isActive).length;
  int get pendingApplications => applications.where((a) => a.isPending).length;
  int get totalProducts => products.length;
  int get pendingProducts => products.where((p) => p.isPending).length;
  int get totalOrders => orders.length;

  /// Sales = value of delivered orders (cash is collected on delivery).
  double get totalSales => orders
      .where((o) => o.status == 'delivered')
      .fold(0.0, (s, o) => s + o.total);

  List<ShopOrder> get recentOrders => orders.take(5).toList();

  // --------------------------------------------------------------- reports
  Map<String, int> get statusSummary {
    final map = <String, int>{
      'pending': 0,
      'confirmed': 0,
      'processing': 0,
      'shipped': 0,
      'delivered': 0,
      'cancelled': 0,
    };
    for (final o in orders) {
      map[o.status] = (map[o.status] ?? 0) + 1;
    }
    return map;
  }

  /// Delivered sales for each of the last 7 days (oldest first).
  List<RankedStat> get salesByDate {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day).subtract(Duration(days: 6 - i)),
    );
    return days.map((d) {
      final total = orders.where((o) {
        if (o.status != 'delivered') return false;
        final c = DateTime.fromMillisecondsSinceEpoch(o.createdAt);
        return c.year == d.year && c.month == d.month && c.day == d.day;
      }).fold(0.0, (s, o) => s + o.total);
      return RankedStat('${d.day}/${d.month}', total);
    }).toList();
  }

  List<RankedStat> get bestSelling {
    final qty = <String, double>{};
    for (final o in orders.where((o) => o.status != 'cancelled')) {
      for (final i in o.items) {
        qty[i.name] = (qty[i.name] ?? 0) + i.quantity;
      }
    }
    final list = qty.entries.map((e) => RankedStat(e.key, e.value)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list.take(5).toList();
  }

  List<RankedStat> get activeSellers {
    final count = <String, double>{};
    final revenue = <String, double>{};
    for (final o in orders) {
      for (final s in o.sellers.where((s) => s.status != 'cancelled')) {
        count[s.storeName] = (count[s.storeName] ?? 0) + 1;
        revenue[s.storeName] = (revenue[s.storeName] ?? 0) + s.subtotal;
      }
    }
    final list = count.entries
        .map((e) => RankedStat(e.key, e.value, revenue[e.key] ?? 0))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list.take(5).toList();
  }

  List<ShopOrder> ordersOfCustomer(String uid) =>
      orders.where((o) => o.customerId == uid).toList();

  ShopOrder? orderById(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  AppUser? userById(String uid) {
    for (final u in users) {
      if (u.uid == uid) return u;
    }
    return null;
  }

  SellerProfile? sellerById(String uid) {
    for (final s in sellers) {
      if (s.uid == uid) return s;
    }
    return null;
  }

  // --------------------------------------------------------------- actions
  Future<bool> _run(String fn, Map<String, dynamic> data, String success) async {
    if (isBusy.value) return false;
    try {
      isBusy.value = true;
      await _functions.call(fn, data);
      Ui.success(success);
      return true;
    } on AppException catch (e) {
      Ui.error(e.message);
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> approveApplication(SellerApplication a) =>
      _reviewApplication(a, status: 'approved');

  Future<bool> rejectApplication(SellerApplication a, String reason) =>
      _reviewApplication(a, status: 'rejected', reason: reason.trim());

  Future<bool> _reviewApplication(
    SellerApplication application, {
    required String status,
    String reason = '',
  }) async {
    if (isBusy.value) return false;
    try {
      isBusy.value = true;
      final now = ServerValue.timestamp;
      final updates = <String, Object?>{
        'sellerApplications/${application.uid}/status': status,
        'sellerApplications/${application.uid}/rejectionReason': reason,
        'sellerApplications/${application.uid}/updatedAt': now,
        'sellerApplications/${application.uid}/reviewedBy':
            FirebaseService.uid,
      };

      if (status == 'approved') {
        updates.addAll({
          'sellers/${application.uid}/userId': application.uid,
          'sellers/${application.uid}/storeName': application.storeName,
          'sellers/${application.uid}/description': application.description,
          'sellers/${application.uid}/phone': application.phone,
          'sellers/${application.uid}/address': application.address,
          'sellers/${application.uid}/logoUrl': application.logoUrl,
          'sellers/${application.uid}/email': application.email,
          'sellers/${application.uid}/fullName': application.fullName,
          'sellers/${application.uid}/status': 'approved',
          'sellers/${application.uid}/createdAt': now,
          'users/${application.uid}/role': 'seller',
        });
      }

      await FirebaseService.db.ref().update(updates);
      Ui.success(
        status == 'approved'
            ? '${application.storeName} approved as a seller.'
            : 'Application rejected.',
      );
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Seller application review failed: ${e.code} ${e.message}');
      Ui.error('Could not update the application (${e.code}).');
      return false;
    } catch (e) {
      debugPrint('Seller application review failed: $e');
      Ui.error('Could not update the application. Please try again.');
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> setSellerActive(String uid, bool active) async {
    try {
      await FirebaseService.db.ref().update({
        'sellers/$uid/status': active ? 'approved' : 'suspended',
        'users/$uid/role': active ? 'seller' : 'customer',
      });
      Ui.success(active ? 'Seller account reactivated.' : 'Seller account suspended.');
      return true;
    } catch (_) {
      Ui.error('Could not update seller status.');
      return false;
    }
  }

  Future<bool> approveProduct(Product p) => _reviewProduct(p, 'approved');

  Future<bool> rejectProduct(Product p, String reason) =>
      _reviewProduct(p, 'rejected', reason: reason.trim());

  Future<bool> _reviewProduct(Product product, String status, {String reason = ''}) async {
    if (isBusy.value) return false;
    try {
      isBusy.value = true;
      await _db.update('products/${product.id}', {
        'status': status,
        'rejectionReason': reason,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success(status == 'approved' ? '${product.name} approved.' : '${product.name} rejected.');
      return true;
    } catch (e) {
      debugPrint('Product review failed: $e');
      Ui.error('Could not update the product review.');
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> setProductActive(Product p, bool active) async {
    try {
      await _db.update('products/${p.id}', {'isActive': active});
      Ui.success(active ? 'Product activated.' : 'Product deactivated.');
      return true;
    } catch (_) {
      Ui.error('Could not update product status.');
      return false;
    }
  }

  Future<bool> editProduct(String id, Map<String, dynamic> fields) async {
    try {
      await _db.update('products/$id', fields);
      Ui.success('Product updated.');
      return true;
    } catch (_) {
      Ui.error('Could not update the product.');
      return false;
    }
  }

  Future<bool> deleteProduct(Product p) async {
    final ok = await Ui.confirm(
      title: 'Delete product',
      message: 'Delete "${p.name}" permanently?',
      confirmText: 'Delete',
      destructive: true,
    );
    if (!ok) return false;
    try {
      await _db.remove('products/${p.id}');
      Ui.success('Product deleted.');
      return true;
    } catch (_) {
      Ui.error('Could not delete the product.');
      return false;
    }
  }

  Future<bool> updateOrderStatus(ShopOrder o, String status, {String? sellerId}) =>
      _run(
        'updateOrderStatus',
        {'orderId': o.id, 'status': status, if (sellerId != null) 'sellerId': sellerId},
        'Order updated to ${capitalize(status)}.',
      );

  Future<bool> setUserDisabled(AppUser u, bool disabled) => _run(
      'setUserDisabled',
      {'uid': u.uid, 'disabled': disabled},
      disabled ? 'Account disabled.' : 'Account reactivated.');
}
