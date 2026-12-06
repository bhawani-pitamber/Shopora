import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/order_model.dart';
import '../controllers/customer_order_controller.dart';

/// Order timeline widget shared by customer and admin screens.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.status});
  final String status;

  static const _steps = ['pending', 'confirmed', 'processing', 'shipped', 'delivered'];

  @override
  Widget build(BuildContext context) {
    if (status == 'cancelled') {
      return Row(children: [
        const Icon(Icons.cancel_rounded, color: AppColors.error),
        const SizedBox(width: 8),
        Text('This order was cancelled',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.error)),
      ]);
    }
    final current = _steps.indexOf(status);
    return Row(
      children: List.generate(_steps.length, (i) {
        final done = i <= current;
        return Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: Container(height: 3, color: i == 0 ? Colors.transparent : (done ? AppColors.primary : AppColors.border))),
              CircleAvatar(
                radius: 11,
                backgroundColor: done ? AppColors.primary : AppColors.border,
                child: Icon(done ? Icons.check : Icons.circle, size: done ? 14 : 6, color: Colors.white),
              ),
              Expanded(child: Container(height: 3, color: i == _steps.length - 1 ? Colors.transparent : (i < current ? AppColors.primary : AppColors.border))),
            ]),
            const SizedBox(height: 6),
            Text(capitalize(_steps[i]),
                style: TextStyle(fontSize: 9.5, fontWeight: done ? FontWeight.w700 : FontWeight.w500, color: done ? AppColors.primary : AppColors.grey)),
          ]),
        );
      }),
    );
  }
}

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _cancel(CustomerOrderController c, ShopOrder o) async {
    final ok = await Ui.confirm(
      title: 'Cancel order',
      message: 'Do you want to cancel order ${shortOrderId(o.id)}?',
      confirmText: 'Yes, cancel',
      destructive: true,
    );
    if (ok) await c.cancel(o);
  }

  Future<void> _receive(CustomerOrderController c, ShopOrder o) async {
    final ok = await Ui.confirm(
      title: 'Confirm receipt',
      message: 'Confirm that you have received all items in this order?',
      confirmText: 'I received it',
    );
    if (ok) await c.confirmReceipt(o);
  }

  Future<void> _review(CustomerOrderController c, ShopOrder o, OrderItem item) async {
    var rating = 5;
    final comment = TextEditingController();
    final submitted = await Get.bottomSheet<bool>(
      StatefulBuilder(builder: (context, setState) {
        return Container(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rate "${item.name}"', style: Theme.of(context).textTheme.titleMedium),
              Center(child: RatingPicker(value: rating, onChanged: (v) => setState(() => rating = v))),
              TextField(
                controller: comment,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'Share your experience (optional)'),
              ),
              const SizedBox(height: 8),
              LoadingButton(label: 'Submit review', onPressed: () => Get.back(result: true)),
            ],
          ),
        );
      }),
      isScrollControlled: true,
    );
    final text = comment.text.trim();
    comment.dispose();
    if (submitted == true) {
      await c.submitReview(order: o, productId: item.productId, rating: rating, comment: text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CustomerOrderController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: Obx(() {
        final o = c.byId(orderId);
        if (o == null) {
          return c.isLoading.value
              ? const LoadingView()
              : const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found', message: 'This order is not available.');
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(shortOrderId(o.id), style: t.titleMedium)),
                  StatusBadge(status: capitalize(o.status)),
                ]),
                Text('Placed ${formatDate(o.createdAt)}', style: t.bodySmall),
                if (o.quoteOnly) ...[
                  const SizedBox(height: 8),
                  Text(
                    'COD request: the seller must confirm final price and stock before fulfillment.',
                    style: t.bodySmall?.copyWith(color: AppColors.warning),
                  ),
                ],
                const SizedBox(height: 16),
                OrderTimeline(status: o.status),
                if (o.sellers.length > 1) ...[
                  const Divider(height: 24),
                  Text('Status by store', style: t.titleSmall),
                  const SizedBox(height: 6),
                  for (final s in o.sellers)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Expanded(child: Text(s.storeName, style: t.bodyMedium)),
                        StatusBadge(status: capitalize(s.status)),
                      ]),
                    ),
                ],
              ]),
            ),
            if (o.canConfirmReceipt) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Your order has been delivered', style: t.titleSmall?.copyWith(color: AppColors.success))),
                  ]),
                  const SizedBox(height: 10),
                  Obx(() => LoadingButton(
                        label: 'Confirm receipt',
                        icon: Icons.inventory_2_outlined,
                        loading: c.isBusy.value,
                        onPressed: () => _receive(c, o),
                      )),
                ]),
              ),
            ],
            if (o.received)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AppCard(
                  child: Row(children: [
                    const Icon(Icons.verified_rounded, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Received on ${formatDate(o.receivedAt)}', style: t.bodyMedium)),
                  ]),
                ),
              ),
            const SectionTitle('Products'),
            for (final item in o.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(children: [
                    Row(children: [
                      NetImage(item.imageUrl, width: 60, height: 60, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                          Text('${money(item.price)} × ${item.quantity}', style: t.bodySmall),
                        ]),
                      ),
                      Text(money(item.total), style: t.titleSmall),
                    ]),
                    if (o.received)
                      Align(
                        alignment: Alignment.centerRight,
                        child: o.reviewed.contains(item.productId)
                            ? Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text('✓ Reviewed', style: t.bodySmall?.copyWith(color: AppColors.success)),
                              )
                            : TextButton.icon(
                                onPressed: () => _review(c, o, item),
                                icon: const Icon(Icons.star_outline_rounded, size: 18),
                                label: const Text('Rate & review'),
                              ),
                      ),
                  ]),
                ),
              ),
            const SectionTitle('Delivery'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppInfoRow(icon: Icons.person_outline, value: o.customerName),
                const SizedBox(height: 8),
                AppInfoRow(icon: Icons.phone_outlined, value: o.phone),
                const SizedBox(height: 8),
                AppInfoRow(icon: Icons.location_on_outlined, value: o.address),
                if (o.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  AppInfoRow(icon: Icons.notes_rounded, value: o.notes),
                ],
              ]),
            ),
            const SectionTitle('Payment'),
            AppCard(
              child: Column(children: [
                KeyValueRow('Method', 'Cash on Delivery'),
                KeyValueRow('Subtotal', money(o.subtotal)),
                KeyValueRow('Delivery fee', o.deliveryFee == 0 ? 'Free' : money(o.deliveryFee)),
                const Divider(),
                KeyValueRow('Total', money(o.total), bold: true),
              ]),
            ),
            if (o.canCancel) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () => _cancel(c, o),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel order'),
              ),
            ],
          ],
        );
      }),
    );
  }
}
