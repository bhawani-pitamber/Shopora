import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/app_user.dart';
import '../controllers/admin_controller.dart';
import 'admin_orders_screen.dart';

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  final c = Get.find<AdminController>();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        final q = _query.trim().toLowerCase();
        final list = c.customers.where((u) =>
            q.isEmpty || u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q) || u.phone.contains(q)).toList();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchBox(hint: 'Search name, email or phone', onChanged: (v) => setState(() => _query = v)),
          ),
          Expanded(
            child: list.isEmpty
                ? const AppEmptyState(icon: Icons.people_outline, title: 'No customers', message: 'No customers match your search.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final u = list[i];
                      return AppCard(
                        onTap: () => Get.to(() => AdminCustomerDetailsScreen(uid: u.uid)),
                        child: Row(children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primaryLight,
                            backgroundImage: u.profileImage.isEmpty ? null : imageProviderFor(u.profileImage),
                            child: u.profileImage.isEmpty ? Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase()) : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(u.name, style: t.titleSmall),
                              Text(u.email, style: t.bodySmall),
                            ]),
                          ),
                          if (u.role == 'seller') const Padding(padding: EdgeInsets.only(right: 6), child: StatusBadge(status: 'Seller')),
                          if (u.isDisabled) const StatusBadge(status: 'Cancelled'),
                        ]),
                      );
                    },
                  ),
          ),
        ]);
      }),
    );
  }
}

class AdminCustomerDetailsScreen extends StatelessWidget {
  const AdminCustomerDetailsScreen({super.key, required this.uid});
  final String uid;

  Future<void> _toggle(AdminController c, AppUser u) async {
    final ok = await Ui.confirm(
      title: u.isDisabled ? 'Reactivate account' : 'Disable account',
      message: u.isDisabled
          ? 'Allow ${u.name} to sign in again?'
          : 'Disable ${u.name}\'s account? They will be signed out and unable to log in.',
      confirmText: u.isDisabled ? 'Reactivate' : 'Disable',
      destructive: !u.isDisabled,
    );
    if (ok) await c.setUserDisabled(u, !u.isDisabled);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Customer profile')),
      body: Obx(() {
        final u = c.userById(uid);
        if (u == null) {
          return const AppEmptyState(icon: Icons.person_off_outlined, title: 'Not found', message: 'This account no longer exists.');
        }
        final orders = c.ordersOfCustomer(uid);
        final spent = orders.where((o) => o.status == 'delivered').fold(0.0, (s, o) => s + o.total);
        return ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: AppColors.primaryLight,
              backgroundImage: u.profileImage.isEmpty ? null : imageProviderFor(u.profileImage),
              child: u.profileImage.isEmpty ? Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase(), style: t.headlineSmall) : null,
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text(u.name, style: t.titleMedium)),
          Center(child: StatusBadge(status: u.isDisabled ? 'Cancelled' : 'Delivered')),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AppInfoRow(icon: Icons.email_outlined, value: u.email),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.phone_outlined, value: u.phone.isEmpty ? 'No phone' : u.phone),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.location_on_outlined, value: u.address.isEmpty ? 'No address' : u.address),
              const SizedBox(height: 6),
              AppInfoRow(icon: Icons.calendar_today_outlined, value: 'Joined ${formatDate(u.createdAt, withTime: false)}'),
              AppInfoRow(icon: Icons.badge_outlined, value: 'Role: ${capitalize(u.role)}'),
            ]),
          ),
          const SizedBox(height: 12),
          StatGrid(cards: [
            StatCard(icon: Icons.receipt_long_outlined, label: 'Orders', value: '${orders.length}'),
            StatCard(icon: Icons.payments_outlined, label: 'Delivered spend', value: money(spent), color: AppColors.success),
          ]),
          SectionTitle('Order history', trailing: orders.isEmpty ? null : TextButton(
            onPressed: () => Get.to(() => Scaffold(
                  appBar: AppBar(title: Text('${u.name}\'s orders')),
                  body: AdminOrdersScreen(customerId: uid),
                )),
            child: const Text('Open'),
          )),
          if (orders.isEmpty)
            Text('This customer has not placed any orders.', style: t.bodyMedium)
          else
            for (final o in orders.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => Get.to(() => AdminOrderDetailsScreen(orderId: o.id)),
                  child: Row(children: [
                    Expanded(child: Text('${shortOrderId(o.id)}\n${formatDate(o.createdAt)}', style: t.bodyMedium)),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(money(o.total), style: t.titleSmall),
                      StatusBadge(status: capitalize(o.status)),
                    ]),
                  ]),
                ),
              ),
          const SizedBox(height: 16),
          if (u.role != 'admin')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: u.isDisabled ? AppColors.success : AppColors.error,
                side: BorderSide(color: u.isDisabled ? AppColors.success : AppColors.error),
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: c.isBusy.value ? null : () => _toggle(c, u),
              icon: Icon(u.isDisabled ? Icons.lock_open_rounded : Icons.block_rounded),
              label: Text(u.isDisabled ? 'Reactivate account' : 'Disable account'),
            ),
        ]);
      }),
    );
  }
}
