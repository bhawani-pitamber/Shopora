import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/order_model.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

/// Orders containing this seller's products (`sellerOrders/{uid}`).
class SellerOrderController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final RxList<SellerOrder> orders = <SellerOrder>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isBusy = false.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('sellerOrders/${FirebaseService.uid}').onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      final list = map.entries
          .map((e) => SellerOrder.fromMap(e.key, asMap(e.value)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      orders.assignAll(list);
      isLoading.value = false;
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  SellerOrder? byId(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  int _count(List<String> statuses) =>
      orders.where((o) => statuses.contains(o.status)).length;

  int get pendingCount => _count(['pending']);
  int get processingCount => _count(['confirmed', 'processing']);
  int get shippedCount => _count(['shipped']);
  int get deliveredCount => _count(['delivered']);
  double get totalSales => orders
      .where((o) => o.status == 'delivered')
      .fold(0.0, (s, o) => s + o.total);

  Future<bool> updateStatus(SellerOrder order, String status) async {
    if (isBusy.value) return false;
    try {
      isBusy.value = true;
      const next = {
        'pending': ['confirmed', 'cancelled'],
        'confirmed': ['processing', 'cancelled'],
        'processing': ['shipped', 'cancelled'],
        'shipped': ['delivered'],
      };
      if (!(next[order.status]?.contains(status) ?? false)) {
        Ui.error('This order status can no longer be changed. Refresh and try again.');
        return false;
      }
      final sid = FirebaseService.uid;
      await FirebaseService.db.ref().update({
        'sellerOrders/$sid/${order.id}/status': status,
        'orders/${order.id}/sellers/$sid/status': status,
      });
      Ui.success('Order marked as ${capitalize(status)}.');
      return true;
    } catch (e) {
      Ui.error('Could not update order status. Please try again.');
      return false;
    } finally {
      isBusy.value = false;
    }
  }
}
