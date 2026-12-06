import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../notifications/views/notification_bell.dart';
import '../controllers/admin_controller.dart';
import 'admin_customers_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_sellers_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _index = 0;

  void goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminController>();
    const titles = ['Admin Dashboard', 'Seller Applications', 'Products', 'Orders', 'More'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: const [NotificationBell(), SizedBox(width: 14)],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          _OverviewTab(onNavigate: goTo),
          const AdminSellersScreen(),
          const AdminProductsScreen(),
          const AdminOrdersScreen(),
          const _MoreTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goTo,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Home'),
          NavigationDestination(
            icon: Obx(() => Badge(isLabelVisible: c.pendingApplications > 0, label: Text('${c.pendingApplications}'), child: const Icon(Icons.storefront_outlined))),
            selectedIcon: const Icon(Icons.storefront_rounded),
            label: 'Sellers',
          ),
          NavigationDestination(
            icon: Obx(() => Badge(isLabelVisible: c.pendingProducts > 0, label: Text('${c.pendingProducts}'), child: const Icon(Icons.inventory_2_outlined))),
            selectedIcon: const Icon(Icons.inventory_2_rounded),
            label: 'Products',
          ),
          const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded), label: 'Orders'),
          const NavigationDestination(icon: Icon(Icons.more_horiz_rounded), label: 'More'),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      return ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Total sales (delivered)', style: t.bodySmall?.copyWith(color: Colors.white70)),
            Text(money(c.totalSales), style: t.headlineMedium?.copyWith(color: Colors.white)),
            const SizedBox(height: 4),
            Text('${c.totalOrders} orders overall', style: t.bodySmall?.copyWith(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 16),
        StatGrid(cards: [
          StatCard(icon: Icons.people_outline, label: 'Customers', value: '${c.totalCustomers}'),
          StatCard(icon: Icons.storefront_outlined, label: 'Approved sellers', value: '${c.approvedSellers}', color: AppColors.success),
          StatCard(icon: Icons.pending_actions_rounded, label: 'Pending applications', value: '${c.pendingApplications}', color: AppColors.warning, onTap: () => onNavigate(1)),
          StatCard(icon: Icons.inventory_2_outlined, label: 'Total products', value: '${c.totalProducts}', color: AppColors.info),
          StatCard(icon: Icons.fact_check_outlined, label: 'Pending products', value: '${c.pendingProducts}', color: AppColors.warning, onTap: () => onNavigate(2)),
          StatCard(icon: Icons.receipt_long_outlined, label: 'Total orders', value: '${c.totalOrders}', color: AppColors.primaryDark, onTap: () => onNavigate(3)),
        ]),
        SectionTitle('Recent orders', trailing: TextButton(onPressed: () => onNavigate(3), child: const Text('View all'))),
        if (c.recentOrders.isEmpty)
          Text('No orders yet.', style: t.bodyMedium)
        else
          for (final o in c.recentOrders)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => Get.to(() => AdminOrderDetailsScreen(orderId: o.id)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(shortOrderId(o.id), style: t.titleSmall),
                      Text('${o.customerName} • ${formatDate(o.createdAt)}', style: t.bodySmall),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(money(o.total), style: t.titleSmall),
                    const SizedBox(height: 4),
                    StatusBadge(status: capitalize(o.status)),
                  ]),
                ]),
              ),
            ),
      ]);
    });
  }
}

class _MoreTab extends StatelessWidget {
  const _MoreTab();

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String sub, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            onTap: onTap,
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        );

    return ListView(padding: const EdgeInsets.all(16), children: [
      tile(Icons.people_alt_outlined, 'Customers', 'View, search and manage customer accounts', () => Get.to(() => const AdminCustomersScreen())),
      tile(Icons.bar_chart_rounded, 'Reports', 'Sales, best sellers and order summary', () => Get.to(() => const AdminReportsScreen())),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          minimumSize: const Size.fromHeight(50),
        ),
        onPressed: Get.find<AuthController>().logout,
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Log out'),
      ),
    ]);
  }
}
