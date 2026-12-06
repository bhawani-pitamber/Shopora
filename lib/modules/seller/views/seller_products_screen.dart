import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/product.dart';
import '../controllers/seller_product_controller.dart';
import 'add_product_screen.dart';

class SellerProductsScreen extends StatelessWidget {
  const SellerProductsScreen({super.key});

  Future<void> _editStock(SellerProductController c, Product p) async {
    final ctrl = TextEditingController(text: '${p.stock}');
    final value = await Get.dialog<int>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Update stock'),
      content: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Stock quantity'),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            final v = int.tryParse(ctrl.text.trim());
            if (v == null || v < 0) {
              Ui.error('Enter a valid stock number.');
              return;
            }
            Get.back(result: v);
          },
          child: const Text('Save'),
        ),
      ],
    ));
    ctrl.dispose();
    if (value != null) await c.updateStock(p, value);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SellerProductController>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      if (c.products.isEmpty) {
        return AppEmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'No products yet',
          message: 'Add your first product. It will be visible to customers once an admin approves it.',
          actionLabel: 'Add product',
          onAction: () => Get.to(() => const AddProductScreen()),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: c.products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final p = c.products[i];
          return AppCard(
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                NetImage(p.imageUrl, width: 76, height: 76),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                    Text(money(p.price), style: t.titleSmall?.copyWith(color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      StatusBadge(status: capitalize(p.status)),
                      if (p.isApproved && !p.isActive) const StatusBadge(status: 'Inactive'),
                    ]),
                  ]),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') Get.to(() => AddProductScreen(product: p));
                    if (v == 'stock') _editStock(c, p);
                    if (v == 'delete') c.delete(p);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'stock', child: Text('Update stock')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
              if (p.isRejected && p.rejectionReason.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(10)),
                  child: Text('Rejected: ${p.rejectionReason}', style: t.bodySmall?.copyWith(color: AppColors.error)),
                ),
              const Divider(height: 20),
              Row(children: [
                Icon(Icons.inventory_outlined, size: 16, color: p.stock <= 5 ? AppColors.error : AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Stock: ${p.stock}', style: t.bodyMedium?.copyWith(color: p.stock <= 5 ? AppColors.error : null)),
                const Spacer(),
                if (p.isApproved) ...[
                  Text(p.isActive ? 'Active' : 'Inactive', style: t.bodySmall),
                  Switch(value: p.isActive, onChanged: (v) => c.setActive(p, v)),
                ] else
                  Text(p.isPending ? 'Awaiting approval' : 'Edit to resubmit', style: t.bodySmall),
              ]),
            ]),
          );
        },
      );
    });
  }
}
