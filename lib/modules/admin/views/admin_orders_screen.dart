import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/order_model.dart';
import '../../customer/views/order_details_screen.dart' show OrderTimeline;
import '../controllers/admin_controller.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key, this.customerId});

  /// When set, only this customer's orders are shown.
  final String? customerId;

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final c = Get.find<AdminController>();
  String _filter = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      final q = _query.trim().toLowerCase();
      final list = c.orders.where((o) {
        if (widget.customerId != null && o.customerId != widget.customerId) return false;
        final okStatus = _filter == 'all' || o.status == _filter;
        final okQuery = q.isEmpty ||
            o.id.toLowerCase().contains(q) ||
            shortOrderId(o.id).toLowerCase().contains(q) ||
            o.customerName.toLowerCase().contains(q);
        return okStatus && okQuery;
      }).toList();

      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SearchBox(hint: 'Search by order ID or customer', onChanged: (v) => setState(() => _query = v)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ChipFilter(
            options: const ['all', 'pending', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled'],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'No orders found', message: 'Try a different search or filter.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return AppCard(
                      onTap: () => Get.to(() => AdminOrderDetailsScreen(orderId: o.id)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(shortOrderId(o.id), style: t.titleSmall)),
                          StatusBadge(status: capitalize(o.status)),
                        ]),
                        const SizedBox(height: 4),
                        Text('${o.customerName} • ${formatDate(o.createdAt)}', style: t.bodySmall),
                        const Divider(height: 18),
                        Row(children: [
                          Text('${o.itemCount} product(s) • ${o.sellers.length} store(s)', style: t.bodyMedium),
                          const Spacer(),
                          Text(money(o.total), style: t.titleSmall?.copyWith(color: AppColors.primary)),
                        ]),
                      ]),
                    );
                  },
                ),
        ),
      ]);
    });
  }
}

class AdminOrderDetailsScreen extends StatelessWidget {
  const AdminOrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  static const _next = {
    'pending': ['confirmed', 'cancelled'],
    'confirmed': ['processing', 'cancelled'],
    'processing': ['shipped', 'cancelled'],
    'shipped': ['delivered'],
  };

  Future<void> _change(AdminController c, ShopOrder o, String status, {String? sellerId, String? store}) async {
    final cancel = status == 'cancelled';
    final ok = await Ui.confirm(
      title: cancel ? 'Cancel order' : 'Update status',
      message: store == null
          ? 'Set ${cancel ? 'all stores of this order' : 'this order'} to ${capitalize(status)}?'
          : 'Set "$store" to ${capitalize(status)}?',
      confirmText: cancel ? 'Cancel order' : 'Update',
      destructive: cancel,
    );
    if (ok) await c.updateOrderStatus(o, status, sellerId: sellerId);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: Obx(() {
        final o = c.orderById(orderId);
        if (o == null) {
          return const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found', message: 'This order is not available.');
        }
        final customer = c.userById(o.customerId);
        final nextOverall = _next[o.status] ?? const <String>[];

        return ListView(padding: const EdgeInsets.all(16), children: [
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(shortOrderId(o.id), style: t.titleMedium)),
                StatusBadge(status: capitalize(o.status)),
              ]),
              Text('Placed ${formatDate(o.createdAt)}', style: t.bodySmall),
              Text('Order ID: ${o.id}', style: t.bodySmall),
              const SizedBox(height: 14),
              OrderTimeline(status: o.status),
              if (o.received)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('✓ Customer confirmed receipt on ${formatDate(o.receivedAt)}',
                      style: t.bodySmall?.copyWith(color: AppColors.success)),
                ),
            ]),
          ),
          const SectionTitle('Customer'),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AppInfoRow(icon: Icons.person_outline, value: o.customerName),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.email_outlined, value: customer?.email ?? '-'),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.phone_outlined, value: o.phone),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.location_on_outlined, value: o.address),
              if (o.notes.isNotEmpty) ...[
                const SizedBox(height: 6),
                AppInfoRow(icon: Icons.notes_rounded, value: o.notes),
              ],
            ]),
          ),
          const SectionTitle('Stores & status'),
          for (final s in o.sellers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(s.storeName, style: t.titleSmall)),
                    StatusBadge(status: capitalize(s.status)),
                  ]),
                  Text('Subtotal ${money(s.subtotal)}', style: t.bodySmall),
                  const SizedBox(height: 4),
                  for (final i in o.items.where((i) => i.sellerId == s.sellerId))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${i.name} × ${i.quantity} — ${money(i.total)}', style: t.bodyMedium),
                    ),
                  if ((_next[s.status] ?? const <String>[]).isNotEmpty && o.sellers.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(spacing: 8, children: [
                        for (final n in _next[s.status]!)
                          OutlinedButton(
                            style: n == 'cancelled' ? OutlinedButton.styleFrom(foregroundColor: AppColors.error) : null,
                            onPressed: c.isBusy.value ? null : () => _change(c, o, n, sellerId: s.sellerId, store: s.storeName),
                            child: Text(capitalize(n)),
                          ),
                      ]),
                    ),
                ]),
              ),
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
          if (nextOverall.isNotEmpty || o.sellers.any((s) => (_next[s.status] ?? []).isNotEmpty)) ...[
            const SectionTitle('Update whole order'),
            Obx(() => Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final n in nextOverall)
                    ElevatedButton(
                      style: n == 'cancelled' ? ElevatedButton.styleFrom(backgroundColor: AppColors.error) : null,
                      onPressed: c.isBusy.value ? null : () => _change(c, o, n),
                      child: Text(n == 'cancelled' ? 'Cancel order' : 'Mark ${capitalize(n)}'),
                    ),
                ])),
          ],
        ]);
      }),
    );
  }
}
