import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../notifications/views/notification_bell.dart';
import '../controllers/cart_controller.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/customer_profile_controller.dart';
import '../controllers/customer_order_controller.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'customer_profile_screen.dart';
import 'my_orders_screen.dart';
import 'wishlist_screen.dart';

/// Customer shell: Home / Wishlist / Orders / Profile tabs.
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    final orders = Get.find<CustomerOrderController>();
    final pages = const [_HomeTab(), WishlistScreen(), MyOrdersScreen(), CustomerProfileScreen()];
    const titles = ['Shopora', 'My Wishlist', 'My Orders', 'My Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          const NotificationBell(),
          const SizedBox(width: 8),
          Obx(() => AppRoundButton(
                icon: Icons.shopping_cart_outlined,
                tooltip: 'Cart',
                showDot: cart.badgeCount > 0,
                onTap: () => Get.to(() => const CartScreen()),
              )),
          const SizedBox(width: 14),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.favorite_border_rounded), selectedIcon: Icon(Icons.favorite_rounded), label: 'Wishlist'),
          NavigationDestination(
            icon: Obx(() => Badge(
                  isLabelVisible: orders.orders.any((o) => o.canConfirmReceipt),
                  smallSize: 9,
                  child: const Icon(Icons.receipt_long_outlined),
                )),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          const NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CatalogController>();
    final profile = Get.find<CustomerProfileController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      if (c.error.value.isNotEmpty) {
        return AppEmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Something went wrong',
          message: c.error.value,
        );
      }

      final filtering = c.isFiltering;
      final list = c.filtered;

      return RefreshIndicator(
        onRefresh: () async => await Future<void>.delayed(const Duration(milliseconds: 400)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('Hello, ${profile.profile.value?.name.split(' ').first ?? 'there'} 👋',
                style: t.titleLarge),
            Text('What would you like to buy today?', style: t.bodyMedium),
            const SizedBox(height: 14),
            SearchBox(hint: 'Search products or stores', onChanged: (v) => c.searchQuery.value = v),
            const SizedBox(height: 12),
            ChipFilter(
              options: ['All', ...AppConstants.categories],
              selected: c.selectedCategory.value,
              onSelected: (v) => c.selectedCategory.value = v,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('${list.length} products', style: t.bodySmall),
                const Spacer(),
                PopupMenuButton<PriceSort>(
                  initialValue: c.sort.value,
                  onSelected: (v) => c.sort.value = v,
                  child: Row(children: [
                    const Icon(Icons.sort_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      c.sort.value == PriceSort.none
                          ? 'Sort by price'
                          : c.sort.value == PriceSort.lowToHigh
                              ? 'Price: Low to High'
                              : 'Price: High to Low',
                      style: t.labelLarge?.copyWith(color: AppColors.primary, fontSize: 13),
                    ),
                  ]),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: PriceSort.none, child: Text('Default')),
                    PopupMenuItem(value: PriceSort.lowToHigh, child: Text('Price: Low to High')),
                    PopupMenuItem(value: PriceSort.highToLow, child: Text('Price: High to Low')),
                  ],
                ),
              ],
            ),
            if (c.allProducts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: AppEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No products yet',
                  message: 'Approved products from sellers will appear here.',
                ),
              )
            else if (filtering) ...[
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No results',
                    message: 'Try a different search or category.',
                    actionLabel: 'Clear filters',
                    onAction: c.clearFilters,
                  ),
                )
              else
                _ProductGrid(products: list),
            ] else ...[
              SectionTitle('Featured'),
              SizedBox(
                height: 250,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: c.featured.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => ProductCard(product: c.featured[i], width: 170),
                ),
              ),
              SectionTitle('Latest products'),
              _ProductGrid(products: c.latest),
            ],
          ],
        ),
      );
    });
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.products});
  final List products;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.66,
      ),
      itemBuilder: (_, i) => ProductCard(product: products[i]),
    );
  }
}
