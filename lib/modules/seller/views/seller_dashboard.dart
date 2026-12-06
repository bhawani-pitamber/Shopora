import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../notifications/views/notification_bell.dart';
import '../controllers/seller_order_controller.dart';
import '../controllers/seller_product_controller.dart';
import '../controllers/seller_profile_controller.dart';
import 'add_product_screen.dart';
import 'seller_orders_screen.dart';
import 'seller_products_screen.dart';
import 'seller_profile_screen.dart';

class SellerDashboard extends StatefulWidget {
  const SellerDashboard({super.key});

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final orders = Get.find<SellerOrderController>();
    const titles = ['Dashboard', 'My Products', 'Orders', 'Store Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: const [NotificationBell(), SizedBox(width: 14)],
      ),
      body: IndexedStack(
        index: _index,
        children: const [_OverviewTab(), SellerProductsScreen(), SellerOrdersScreen(), SellerProfileScreen()],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => Get.to(() => const AddProductScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Overview'),
          const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2_rounded), label: 'Products'),
          NavigationDestination(
            icon: Obx(() => Badge(
                  isLabelVisible: orders.pendingCount > 0,
                  label: Text('${orders.pendingCount}'),
                  child: const Icon(Icons.receipt_long_outlined),
                )),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront_rounded), label: 'Store'),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    final products = Get.find<SellerProductController>();
    final orders = Get.find<SellerOrderController>();
    final store = Get.find<SellerProfileController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (products.isLoading.value || orders.isLoading.value || store.isLoading.value) {
        return const LoadingView();
      }
      final s = store.store.value;
      final low = products.lowStock;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              NetImage(s?.logoUrl ?? '', width: 54, height: 54, radius: 16, icon: Icons.storefront_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s?.storeName ?? 'My Store', style: t.titleMedium?.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('Total sales', style: t.bodySmall?.copyWith(color: Colors.white70)),
                  Text(money(orders.totalSales),
                      style: t.headlineSmall?.copyWith(color: Colors.white)),
                ]),
              ),
            ]),
          ),
          if (s != null && !s.isActive)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(14)),
                child: const Text('Your seller account is suspended. Contact the admin.',
                    style: TextStyle(color: AppColors.error)),
              ),
            ),
          const SizedBox(height: 16),
          StatGrid(cards: [
            StatCard(icon: Icons.inventory_2_outlined, label: 'Total products', value: '${products.totalProducts}'),
            StatCard(icon: Icons.check_circle_outline, label: 'Active products', value: '${products.activeProducts}', color: AppColors.success),
            StatCard(icon: Icons.schedule_rounded, label: 'Pending orders', value: '${orders.pendingCount}', color: AppColors.warning),
            StatCard(icon: Icons.sync_rounded, label: 'Processing orders', value: '${orders.processingCount}', color: AppColors.info),
            StatCard(icon: Icons.local_shipping_outlined, label: 'Shipped orders', value: '${orders.shippedCount}', color: AppColors.info),
            StatCard(icon: Icons.task_alt_rounded, label: 'Delivered orders', value: '${orders.deliveredCount}', color: AppColors.success),
          ]),
          if (products.pendingApproval > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AppCard(
                child: Row(children: [
                  const Icon(Icons.hourglass_top_rounded, color: AppColors.warning),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${products.pendingApproval} product(s) waiting for admin approval', style: t.bodyMedium)),
                ]),
              ),
            ),
          SectionTitle('Low stock (${low.length})'),
          if (low.isEmpty)
            Text('All products have enough stock.', style: t.bodyMedium)
          else
            for (final p in low)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => Get.to(() => AddProductScreen(product: p)),
                  child: Row(children: [
                    NetImage(p.imageUrl, width: 44, height: 44, radius: 10),
                    const SizedBox(width: 10),
                    Expanded(child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall)),
                    Text(p.stock == 0 ? 'Out of stock' : '${p.stock} left',
                        style: t.bodyMedium?.copyWith(color: AppColors.error, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
        ],
      );
    });
  }
}
