import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/common_widgets.dart';
import '../controllers/customer_order_controller.dart';
import 'order_details_screen.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final orders = Get.find<CustomerOrderController>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                height: 120,
                width: 120,
                decoration: const BoxDecoration(color: AppColors.successLight, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 70, color: AppColors.success),
              ),
              const SizedBox(height: 24),
              Text('Order request sent!', style: t.headlineSmall),
              const SizedBox(height: 8),
              Text('Thank you for shopping with Shopora.\nThe seller will confirm stock and the final COD amount before fulfillment.',
                  textAlign: TextAlign.center, style: t.bodyMedium),
              const SizedBox(height: 20),
              Obx(() {
                final o = orders.byId(orderId);
                return AppCard(
                  child: Column(children: [
                    KeyValueRow('Order number', shortOrderId(orderId)),
                    if (o != null) ...[
                      KeyValueRow('Items', '${o.itemCount}'),
                      KeyValueRow('Estimated total', money(o.total)),
                      KeyValueRow('Payment', 'Cash on Delivery'),
                    ],
                  ]),
                );
              }),
              const Spacer(),
              LoadingButton(
                label: 'Track my order',
                icon: Icons.local_shipping_outlined,
                onPressed: () {
                  Get.back();
                  Get.to(() => OrderDetailsScreen(orderId: orderId));
                },
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: Get.back, child: const Text('Continue shopping')),
            ],
          ),
        ),
      ),
    );
  }
}
