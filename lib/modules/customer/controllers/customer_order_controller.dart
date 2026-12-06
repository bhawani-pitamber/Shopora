import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/order_model.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/services/functions_service.dart';

/// Real-time list of the signed-in customer's orders + customer actions.
class CustomerOrderController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();
  final FunctionsService _functions = Get.find<FunctionsService>();

  final RxList<ShopOrder> orders = <ShopOrder>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isBusy = false.obs;

  StreamSubscription<DatabaseEvent>? _sub;

  @override
  void onInit() {
    super.onInit();
    final query = _db
        .ref('orders')
        .orderByChild('customerId')
        .equalTo(FirebaseService.uid);
    _sub = query.onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      final list = map.entries
          .map((e) => ShopOrder.fromMap(e.key, asMap(e.value)))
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

  ShopOrder? byId(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  Future<bool> _run(Future<void> Function() action, String success) async {
    if (isBusy.value) return false;
    try {
      isBusy.value = true;
      await action();
      Ui.success(success);
      return true;
    } on AppException catch (e) {
      Ui.error(e.message);
      return false;
    } catch (_) {
      Ui.error('Could not update the order. Please try again.');
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> cancel(ShopOrder order) => _run(
        () => _functions.call('cancelOrder', {'orderId': order.id}),
        'Order cancelled.',
      );

  Future<bool> confirmReceipt(ShopOrder order) => _run(
        () => FirebaseService.db.ref('orders/${order.id}').update({
          'received': true,
          'receivedAt': ServerValue.timestamp,
        }),
        'Thanks! Order marked as received.',
      );

  Future<bool> submitReview({
    required ShopOrder order,
    required String productId,
    required int rating,
    required String comment,
  }) =>
      _run(
        () => _functions.call('submitReview', {
          'orderId': order.id,
          'productId': productId,
          'rating': rating,
          'comment': comment,
        }),
        'Thanks for your review!',
      );
}
