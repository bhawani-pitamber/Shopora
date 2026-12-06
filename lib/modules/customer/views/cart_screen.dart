import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/cart_item.dart';
import '../controllers/cart_controller.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CartController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        actions: [
          Obx(() => c.items.isEmpty
              ? const SizedBox.shrink()
              : TextButton(onPressed: c.clear, child: const Text('Clear'))),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        if (c.items.isEmpty) {
          return AppEmptyState(
            icon: Icons.shopping_cart_outlined,
            title: 'Your cart is empty',
            message: 'Add products to your cart and they will appear here.',
            actionLabel: 'Continue shopping',
            onAction: Get.back,
          );
        }
        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: c.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _CartRow(item: c.items[i]),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: AppColors.softShadow,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KeyValueRow('Subtotal (${c.totalItems} items)', money(c.subtotal)),
                    KeyValueRow('Delivery fee',
                        c.deliveryFee == 0 ? 'Free' : money(c.deliveryFee)),
                    const Divider(),
                    KeyValueRow('Total payable', money(c.total), bold: true),
                    const SizedBox(height: 12),
                    LoadingButton(
                      label: 'Proceed to checkout',
                      icon: Icons.lock_outline_rounded,
                      onPressed: c.availableItems.isEmpty
                          ? null
                          : () => Get.to(() => CheckoutScreen(items: c.availableItems)),
                    ),
                    if (c.availableItems.length != c.items.length)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Unavailable items are not included in your order.',
                            style: t.bodySmall),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CartController>();
    final t = Theme.of(context).textTheme;
    final p = item.product;
    final available = item.isAvailable;

    return AppCard(
      child: Row(
        children: [
          Opacity(
            opacity: available ? 1 : 0.5,
            child: NetImage(p?.imageUrl ?? '', width: 78, height: 78),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p?.name ?? 'Unavailable product',
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                const SizedBox(height: 2),
                if (p != null) Text(money(p.price), style: t.titleSmall?.copyWith(color: AppColors.primary)),
                const SizedBox(height: 6),
                if (!available)
                  Text(
                    p == null || !p.isVisible ? 'No longer available' : 'Out of stock',
                    style: t.bodySmall?.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
                  )
                else
                  QtyStepper(
                    compact: true,
                    value: item.quantity,
                    onMinus: () => c.decrease(item),
                    onPlus: item.quantity < p!.stock ? () => c.increase(item) : null,
                  ),
                if (available && item.quantity >= p!.stock)
                  Text('Max stock reached', style: t.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => c.remove(item),
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
