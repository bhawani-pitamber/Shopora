import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/common_widgets.dart';
import '../controllers/admin_controller.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminController>();
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        final sales = c.salesByDate;
        final status = c.statusSummary;
        final avg = c.orders.where((o) => o.status == 'delivered').isEmpty
            ? 0.0
            : c.totalSales / c.orders.where((o) => o.status == 'delivered').length;

        return ListView(padding: const EdgeInsets.all(16), children: [
          StatGrid(cards: [
            StatCard(icon: Icons.receipt_long_outlined, label: 'Total orders', value: '${c.totalOrders}'),
            StatCard(icon: Icons.payments_outlined, label: 'Total sales', value: money(c.totalSales), color: AppColors.success),
            StatCard(icon: Icons.task_alt_rounded, label: 'Delivered orders', value: '${status['delivered']}', color: AppColors.success),
            StatCard(icon: Icons.trending_up_rounded, label: 'Avg. order value', value: money(avg), color: AppColors.info),
          ]),
          const SectionTitle('Sales — last 7 days (delivered)'),
          AppCard(child: ColumnChart(labels: sales.map((e) => e.label).toList(), values: sales.map((e) => e.value).toList())),
          const SectionTitle('Order status summary'),
          AppCard(
            child: BarList(
              entries: status.entries.map((e) => MapEntry(capitalize(e.key), e.value.toDouble())).toList(),
            ),
          ),
          const SectionTitle('Best-selling products (units)'),
          AppCard(child: BarList(entries: c.bestSelling.map((e) => MapEntry(e.label, e.value)).toList())),
          const SectionTitle('Most active sellers (orders)'),
          AppCard(
            child: c.activeSellers.isEmpty
                ? Text('No data yet.', style: t.bodySmall)
                : Column(children: [
                    for (final s in c.activeSellers)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Expanded(child: Text(s.label, style: t.titleSmall)),
                          Text('${s.value.toInt()} orders', style: t.bodyMedium),
                          const SizedBox(width: 12),
                          Text(money(s.secondary), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
                        ]),
                      ),
                  ]),
          ),
        ]);
      }),
    );
  }
}
