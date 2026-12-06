import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/order_model.dart';
import '../../customer/views/order_details_screen.dart' show OrderTimeline;
import '../controllers/seller_order_controller.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SellerOrderController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      final list = _filter == 'all' ? c.orders.toList() : c.orders.where((o) => o.status == _filter).toList();
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: ChipFilter(
            options: const ['all', 'pending', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled'],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders',
                  message: 'Orders containing your products will appear here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return AppCard(
                      onTap: () => Get.to(() => SellerOrderDetailsScreen(orderId: o.id)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(shortOrderId(o.id), style: t.titleSmall)),
                          StatusBadge(status: capitalize(o.status)),
                        ]),
                        const SizedBox(height: 6),
                        Text('${o.customerName} • ${o.phone}', style: t.bodyMedium),
                        Text(formatDate(o.createdAt), style: t.bodySmall),
                        if (o.quoteOnly)
                          Text('Confirm current stock and amount with the customer.', style: t.bodySmall),
                        const Divider(height: 20),
                        Row(children: [
                          Text('${o.items.length} product${o.items.length == 1 ? '' : 's'}', style: t.bodyMedium),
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

class SellerOrderDetailsScreen extends StatelessWidget {
  const SellerOrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  /// Allowed next steps for a seller.
  static const _next = {
    'pending': ['confirmed'],
    'confirmed': ['processing'],
    'processing': ['shipped'],
    'shipped': ['delivered'],
  };
  static const _labels = {
    'confirmed': 'Accept order',
    'processing': 'Start processing',
    'shipped': 'Mark as shipped',
    'delivered': 'Mark as delivered',
  };

  Future<void> _change(SellerOrderController c, SellerOrder o, String status) async {
    final cancel = status == 'cancelled';
    final ok = await Ui.confirm(
      title: cancel ? 'Reject order' : 'Update order',
      message: cancel
          ? 'Reject this COD request? The customer will see it as cancelled.'
          : 'Set order status to ${capitalize(status)}?',
      confirmText: cancel ? 'Reject' : 'Confirm',
      destructive: cancel,
    );
    if (ok) await c.updateStatus(o, status);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SellerOrderController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: Obx(() {
        final o = c.byId(orderId);
        if (o == null) {
          return const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found', message: 'This order is not available.');
        }
        final next = (_next[o.status] ?? const <String>[]);
        final canReject = ['pending', 'confirmed', 'processing'].contains(o.status);

        return ListView(padding: const EdgeInsets.all(16), children: [
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(shortOrderId(o.id), style: t.titleMedium)),
                StatusBadge(status: capitalize(o.status)),
              ]),
              Text(formatDate(o.createdAt), style: t.bodySmall),
              const SizedBox(height: 16),
              OrderTimeline(status: o.status),
            ]),
          ),
          const SectionTitle('Customer'),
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
          const SectionTitle('Your products in this order'),
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Row(children: [
                  NetImage(i.imageUrl, width: 56, height: 56, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                      Text('${money(i.price)} × ${i.quantity}', style: t.bodySmall),
                    ]),
                  ),
                  Text(money(i.total), style: t.titleSmall),
                ]),
              ),
            ),
          AppCard(child: KeyValueRow('Your order total', money(o.total), bold: true)),
          const SizedBox(height: 16),
          if (next.isNotEmpty || canReject)
            Obx(() => Column(children: [
                  for (final s in next)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LoadingButton(
                        label: _labels[s] ?? capitalize(s),
                        loading: c.isBusy.value,
                        onPressed: () => _change(c, o, s),
                      ),
                    ),
                  if (canReject)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: c.isBusy.value ? null : () => _change(c, o, 'cancelled'),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Reject / cancel order'),
                    ),
                ])),
        ]);
      }),
    );
  }
}
