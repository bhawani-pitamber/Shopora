import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/product.dart';
import '../controllers/admin_controller.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final c = Get.find<AdminController>();
  String _filter = 'pending';
  String _query = '';

  Future<void> _reject(Product p) async {
    final reason = await Ui.askText(title: 'Reject product', hint: 'Reason for rejection', confirmText: 'Reject');
    if (reason != null) await c.rejectProduct(p, reason);
  }

  Future<void> _edit(Product p) async {
    final name = TextEditingController(text: p.name);
    final desc = TextEditingController(text: p.description);
    final price = TextEditingController(text: p.price.toStringAsFixed(0));
    final stock = TextEditingController(text: '${p.stock}');
    var category = AppConstants.categories.contains(p.category) ? p.category : AppConstants.categories.first;

    final save = await Get.dialog<bool>(StatefulBuilder(builder: (context, setState) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit product'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 10),
            TextField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 10),
            TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price')),
            const SizedBox(height: 10),
            TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: AppConstants.categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => category = v ?? category),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Save')),
        ],
      );
    }));

    if (save == true) {
      final pr = double.tryParse(price.text.trim());
      final st = int.tryParse(stock.text.trim());
      if (pr == null || pr <= 0 || st == null || st < 0 || name.text.trim().length < 2) {
        Ui.error('Please enter valid values.');
      } else {
        await c.editProduct(p.id, {
          'name': name.text.trim(),
          'description': desc.text.trim(),
          'price': pr,
          'stock': st,
          'category': category,
        });
      }
    }
    for (final x in [name, desc, price, stock]) {
      x.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      if (c.isLoading.value) return const LoadingView();
      final q = _query.trim().toLowerCase();
      final list = c.products.where((p) {
        final okStatus = _filter == 'all' || p.status == _filter;
        final okQuery = q.isEmpty || p.name.toLowerCase().contains(q) || p.storeName.toLowerCase().contains(q);
        return okStatus && okQuery;
      }).toList();

      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SearchBox(hint: 'Search product or store', onChanged: (v) => setState(() => _query = v)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ChipFilter(
            options: const ['pending', 'approved', 'rejected', 'all'],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const AppEmptyState(icon: Icons.inventory_2_outlined, title: 'No products', message: 'No products match this filter.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    return AppCard(
                      child: Column(children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          NetImage(p.imageUrl, width: 76, height: 76),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                              Text('${p.storeName} • ${p.category}', style: t.bodySmall),
                              Text('${money(p.price)} • Stock ${p.stock}', style: t.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Wrap(spacing: 6, children: [
                                StatusBadge(status: capitalize(p.status)),
                                if (!p.isActive) const StatusBadge(status: 'Inactive'),
                              ]),
                            ]),
                          ),
                        ]),
                        if (p.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Align(alignment: Alignment.centerLeft, child: Text(p.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: t.bodySmall)),
                          ),
                        const Divider(height: 20),
                        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
                          if (!p.isApproved)
                            FilledButton.tonal(onPressed: c.isBusy.value ? null : () => c.approveProduct(p), child: const Text('Approve')),
                          if (!p.isRejected)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                              onPressed: c.isBusy.value ? null : () => _reject(p),
                              child: const Text('Reject'),
                            ),
                          OutlinedButton(onPressed: () => _edit(p), child: const Text('Edit')),
                          if (p.isApproved)
                            OutlinedButton(
                              onPressed: c.isBusy.value ? null : () => c.setProductActive(p, !p.isActive),
                              child: Text(p.isActive ? 'Deactivate' : 'Activate'),
                            ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: c.isBusy.value ? null : () => c.deleteProduct(p),
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                          ),
                        ]),
                      ]),
                    );
                  },
                ),
        ),
      ]);
    });
  }
}
