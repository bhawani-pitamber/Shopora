import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/cart_item.dart';
import '../../../data/services/firebase_service.dart';

/// Creates pending COD requests directly in Realtime Database.
/// Sellers must confirm current price and stock before fulfillment.
class CheckoutController extends GetxController {
  final RxBool isPlacing = false.obs;

  Future<String?> placeOrder({
    required List<CartItem> items,
    required String name,
    required String phone,
    required String address,
    required String notes,
    bool clearCart = true,
  }) async {
    if (isPlacing.value) return null;
    final uid = FirebaseService.uid;
    final user = FirebaseService.currentUser;
    if (uid.isEmpty || user == null || !user.emailVerified) {
      Ui.error('Sign in with a verified email before placing an order.');
      return null;
    }

    try {
      isPlacing.value = true;
      final ref = FirebaseService.db.ref('orders').push();
      final orderId = ref.key;
      if (orderId == null) throw StateError('Could not create an order ID.');

      final orderItems = <String, Map<String, dynamic>>{};
      final sellerParts = <String, Map<String, dynamic>>{};
      final sellerItems = <String, Map<String, Map<String, dynamic>>>{};
      var subtotal = 0.0;

      for (final cartItem in items) {
        final snapshot =
            await FirebaseService.db.ref('products/${cartItem.productId}').get();
        final product = asMap(snapshot.value);
        if (!snapshot.exists ||
            product['status'] != 'approved' ||
            product['isActive'] == false) {
          throw StateError('A product in your cart is no longer available.');
        }
        final sellerId = toStr(product['sellerId']);
        final quantity = cartItem.quantity;
        final price = toDouble(product['price']);
        final stock = toInt(product['stock']);
        if (sellerId.isEmpty || sellerId == uid) {
          throw StateError('You cannot order your own store products.');
        }
        if (quantity < 1 || quantity > stock) {
          throw StateError(
            'Only $stock of "${toStr(product['name'], 'this product')}" are currently available. Ask the seller to confirm stock.',
          );
        }

        final line = <String, dynamic>{
          'sellerId': sellerId,
          'name': toStr(product['name']),
          'imageUrl': toStr(product['imageUrl']),
          'price': price,
          'quantity': quantity,
        };
        orderItems[cartItem.productId] = line;
        sellerItems.putIfAbsent(sellerId, () => {})[cartItem.productId] = line;
        final lineTotal = price * quantity;
        subtotal += lineTotal;
        final part = sellerParts.putIfAbsent(sellerId, () => {
          'storeName': toStr(product['storeName'], 'Store'),
          'status': 'pending',
          'subtotal': 0.0,
        });
        part['subtotal'] = (part['subtotal'] as double) + lineTotal;
      }

      if (orderItems.isEmpty) throw StateError('Your cart is empty.');

      final deliveryFee = AppConstants.deliveryFeeFor(subtotal);
      final now = ServerValue.timestamp;
      await ref.set({
        'customerId': uid,
        'customerName': name.trim(),
        'phone': phone.trim(),
        'deliveryAddress': address.trim(),
        'notes': notes.trim(),
        'items': orderItems,
        'sellers': sellerParts,
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'total': subtotal + deliveryFee,
        'paymentMethod': 'COD',
        'status': 'pending',
        'quoteOnly': true,
        'received': false,
        'createdAt': now,
        'updatedAt': now,
      });

      // Store seller-specific copies only after the customer order exists.
      for (final entry in sellerItems.entries) {
        final sellerId = entry.key;
        final part = sellerParts[sellerId]!;
        try {
          await FirebaseService.db.ref('sellerOrders/$sellerId/$orderId').set({
            'customerId': uid,
            'customerName': name.trim(),
            'phone': phone.trim(),
            'deliveryAddress': address.trim(),
            'notes': notes.trim(),
            'items': entry.value,
            'total': part['subtotal'],
            'status': 'pending',
            'quoteOnly': true,
            'createdAt': now,
            'updatedAt': now,
          });
        } catch (_) {
          // The admin can still review the saved order at orders/{orderId}.
        }
      }

      if (clearCart) {
        for (final item in items) {
          await FirebaseService.db.ref('carts/$uid/${item.productId}').remove();
        }
      }
      Ui.success('Order request sent. The seller will confirm price and stock.');
      return orderId;
    } on FirebaseException catch (error) {
      Ui.error('Could not save the order (${error.code}). Please try again.');
      return null;
    } catch (error) {
      Ui.error(error.toString().replaceFirst('Bad state: ', ''), title: 'Order failed');
      return null;
    } finally {
      isPlacing.value = false;
    }
  }
}
