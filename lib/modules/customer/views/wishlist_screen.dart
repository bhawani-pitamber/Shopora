import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../controllers/wishlist_controller.dart';
import 'product_details_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<WishlistController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      final items = c.products;
      if (items.isEmpty) {
        return const AppEmptyState(
          icon: Icons.favorite_border_rounded,
          title: 'Your wishlist is empty',
          message: 'Tap the heart on any product to save it here.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final p = items[i];
          return AppCard(
            onTap: () => Get.to(() => ProductDetailsScreen(productId: p.id)),
            child: Row(
              children: [
                NetImage(p.imageUrl, width: 80, height: 80),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                      const SizedBox(height: 2),
                      Text(money(p.price), style: t.titleSmall?.copyWith(color: AppColors.primary)),
                      const SizedBox(height: 6),
                      Row(children: [
                        SizedBox(
                          height: 32,
                          child: ElevatedButton(
                            onPressed: p.inStock ? () => c.moveToCart(p) : null,
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: Text(p.inStock ? 'Move to cart' : 'Out of stock',
                                style: const TextStyle(fontSize: 12.5)),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: () => c.remove(p.id),
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                ),
              ],
            ),
          );
        },
      );
    });
  }
}
