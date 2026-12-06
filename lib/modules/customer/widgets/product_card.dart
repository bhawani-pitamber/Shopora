import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/product.dart';
import '../controllers/cart_controller.dart';
import '../controllers/wishlist_controller.dart';
import '../views/product_details_screen.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.width});
  final Product product;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final wishlist = Get.find<WishlistController>();
    final cart = Get.find<CartController>();

    return SizedBox(
      width: width,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => Get.to(() => ProductDetailsScreen(productId: product.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: NetImage(product.imageUrl, radius: 18, width: double.infinity),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Obx(() {
                      final fav = wishlist.isFavorite(product.id);
                      return InkWell(
                        onTap: () => wishlist.toggle(product),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.white,
                          child: Icon(
                            fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            size: 18,
                            color: fav ? AppColors.error : AppColors.textSecondary,
                          ),
                        ),
                      );
                    }),
                  ),
                  if (!product.inStock)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Out of stock',
                            style: TextStyle(color: Colors.white, fontSize: 10)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                  Text(product.storeName,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(money(product.price),
                            style: t.titleSmall?.copyWith(color: AppColors.primary)),
                      ),
                      if (product.hasRating)
                        StarRating(rating: product.rating, size: 12),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: OutlinedButton.icon(
                      onPressed: product.inStock ? () => cart.add(product) : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                      label: const Text('Add', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
