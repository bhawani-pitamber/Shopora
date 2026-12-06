import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../controllers/customer_order_controller.dart';
import 'order_details_screen.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CustomerOrderController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      if (c.orders.isEmpty) {
        return const AppEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No orders yet',
          message: 'When you place an order it will appear here.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: c.orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final o = c.orders[i];
          return AppCard(
            onTap: () => Get.to(() => OrderDetailsScreen(orderId: o.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(shortOrderId(o.id), style: t.titleSmall)),
                  StatusBadge(status: capitalize(o.status)),
                ]),
                const SizedBox(height: 8),
                Text(formatDate(o.createdAt), style: t.bodySmall),
                const Divider(height: 20),
                Row(children: [
                  Text('${o.itemCount} product${o.itemCount == 1 ? '' : 's'}', style: t.bodyMedium),
                  const Spacer(),
                  Text(money(o.total), style: t.titleSmall?.copyWith(color: AppColors.primary)),
                ]),
                if (o.canConfirmReceipt) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Delivered! Tap to confirm you received it.',
                            style: t.bodySmall?.copyWith(color: AppColors.success, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ),
                ],
              ],
            ),
          );
        },
      );
    });
  }
}
