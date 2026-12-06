import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/models/cart_item.dart';
import '../../../data/models/product.dart';
import '../controllers/cart_controller.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/wishlist_controller.dart';
import 'checkout_screen.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.productId});
  final String productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final catalog = Get.find<CatalogController>();
  final cart = Get.find<CartController>();
  final wishlist = Get.find<WishlistController>();
  int _qty = 1;
  late final Future<List<Review>> _reviews = catalog.loadReviews(widget.productId);

  Future<void> _buyNow(Product p) async {
    if (_qty > p.stock) {
      Ui.error('Only ${p.stock} in stock.');
      return;
    }
    Get.to(() => CheckoutScreen(
          items: [CartItem(productId: p.id, quantity: _qty, product: p)],
          isBuyNow: true,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Obx(() {
      final p = catalog.byId(widget.productId);
      if (p == null) {
        return Scaffold(
          appBar: AppBar(),
          body: catalog.isLoading.value
              ? const LoadingView()
              : const AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Product unavailable',
                  message: 'This product is no longer available.',
                ),
        );
      }
      // Keep quantity inside the live stock limit.
      if (p.stock > 0 && _qty > p.stock) _qty = p.stock;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Product details'),
          actions: [
            Obx(() => IconButton(
                  onPressed: () => wishlist.toggle(p),
                  icon: Icon(
                    wishlist.isFavorite(p.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: wishlist.isFavorite(p.id) ? AppColors.error : AppColors.primary,
                  ),
                )),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            NetImage(p.imageUrl, width: double.infinity, height: 280, radius: 22),
            const SizedBox(height: 16),
            Text(p.name, style: t.headlineSmall),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(money(p.price), style: t.titleLarge?.copyWith(color: AppColors.primary)),
                const Spacer(),
                if (p.hasRating) StarRating(rating: p.rating, count: p.ratingCount),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _Tag(Icons.category_outlined, p.category),
              _Tag(Icons.storefront_outlined, p.storeName),
              _Tag(
                p.inStock ? Icons.check_circle_outline : Icons.cancel_outlined,
                p.inStock ? '${p.stock} in stock' : 'Out of stock',
                color: p.inStock ? AppColors.success : AppColors.error,
              ),
            ]),
            const SectionTitle('Description'),
            Text(p.description.isEmpty ? 'No description provided.' : p.description,
                style: t.bodyMedium?.copyWith(height: 1.5)),
            const SizedBox(height: 18),
            if (p.inStock)
              Row(
                children: [
                  Text('Quantity', style: t.titleSmall),
                  const Spacer(),
                  QtyStepper(
                    value: _qty,
                    onMinus: _qty > 1 ? () => setState(() => _qty--) : null,
                    onPlus: _qty < p.stock ? () => setState(() => _qty++) : null,
                  ),
                ],
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    onPressed: p.inStock ? () => cart.add(p, quantity: _qty) : null,
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('Add to cart'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    onPressed: p.inStock ? () => _buyNow(p) : null,
                    child: const Text('Buy now'),
                  ),
                ),
              ],
            ),
            const SectionTitle('Customer reviews'),
            FutureBuilder<List<Review>>(
              future: _reviews,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(padding: EdgeInsets.all(16), child: LoadingView());
                }
                final reviews = snap.data ?? [];
                if (reviews.isEmpty) {
                  return Text('No reviews yet.', style: t.bodyMedium);
                }
                return Column(
                  children: reviews
                      .map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(child: Text(r.customerName, style: t.titleSmall)),
                                    StarRating(rating: r.rating.toDouble()),
                                  ]),
                                  if (r.comment.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(r.comment, style: t.bodyMedium),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(formatDate(r.createdAt, withTime: false), style: t.bodySmall),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      );
    });
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.icon, this.text, {this.color = AppColors.primary});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
