import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/seller_order_controller.dart';
import '../controllers/seller_product_controller.dart';
import '../controllers/seller_profile_controller.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  final c = Get.find<SellerProfileController>();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  PickedImage? _logo;
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    _fill();
    _worker = once(c.store, (_) => _fill());
  }

  void _fill() {
    final s = c.store.value;
    if (s == null) return;
    _name.text = s.storeName;
    _desc.text = s.description;
    _phone.text = s.phone;
    _address.text = s.address;
  }

  @override
  void dispose() {
    _worker?.dispose();
    for (final x in [_name, _desc, _phone, _address]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await c.save(
      storeName: _name.text,
      description: _desc.text,
      phone: _phone.text,
      address: _address.text,
      newLogo: _logo,
    );
    if (ok && mounted) setState(() => _logo = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final products = Get.find<SellerProductController>();
    final orders = Get.find<SellerOrderController>();

    return Obx(() {
      final s = c.store.value;
      if (c.isLoading.value) return const LoadingView();
      if (s == null) {
        return const AppEmptyState(icon: Icons.storefront_outlined, title: 'No store profile', message: 'Your store profile could not be found.');
      }
      return ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: InkWell(
            onTap: () async {
              final img = await pickImage();
              if (img != null) setState(() => _logo = img);
            },
            child: Stack(children: [
              Container(
                height: 100,
                width: 100,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(26),
                  image: _logo != null ? DecorationImage(image: MemoryImage(_logo!.bytes), fit: BoxFit.cover) : null,
                ),
                child: _logo != null
                    ? null
                    : NetImage(s.logoUrl, radius: 26, width: 100, height: 100, icon: Icons.storefront_rounded),
              ),
              const Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(radius: 16, backgroundColor: AppColors.primary, child: Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Center(child: Text(s.email, style: t.bodySmall)),
        const SizedBox(height: 14),
        StatGrid(cards: [
          StatCard(icon: Icons.inventory_2_outlined, label: 'Products', value: '${products.totalProducts}'),
          StatCard(icon: Icons.receipt_long_outlined, label: 'Orders', value: '${orders.orders.length}', color: AppColors.info),
          StatCard(icon: Icons.task_alt_rounded, label: 'Delivered', value: '${orders.deliveredCount}', color: AppColors.success),
          StatCard(icon: Icons.payments_outlined, label: 'Sales', value: money(orders.totalSales), color: AppColors.warning),
        ]),
        const SizedBox(height: 16),
        AppSectionCard(
          icon: Icons.edit_outlined,
          title: 'Store information',
          children: [
            Form(
              key: _formKey,
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Store name'),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Store name must be at least 3 characters' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 characters' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                  validator: (v) => RegExp(r'^[0-9+\-\s]{7,20}$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid phone number',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Store address'),
                  validator: (v) => (v == null || v.trim().length < 8) ? 'Enter your store address' : null,
                ),
                const SizedBox(height: 16),
                Obx(() => LoadingButton(label: 'Save changes', loading: c.isSaving.value, onPressed: _save)),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 16),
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
    });
  }
}
