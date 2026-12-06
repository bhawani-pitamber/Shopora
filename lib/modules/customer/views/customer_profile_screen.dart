import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../seller/views/seller_application_screen.dart';
import '../controllers/customer_profile_controller.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  final c = Get.find<CustomerProfileController>();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    _fill();
    _worker = once(c.profile, (_) => _fill());
  }

  void _fill() {
    final p = c.profile.value;
    if (p == null) return;
    _name.text = p.name;
    _phone.text = p.phone;
    _address.text = p.address;
  }

  @override
  void dispose() {
    _worker?.dispose();
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await c.save(name: _name.text, phone: _phone.text, address: _address.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final p = c.profile.value;
      if (p == null) return const LoadingView();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: p.profileImage.isEmpty ? null : imageProviderFor(p.profileImage),
                child: p.profileImage.isEmpty
                    ? Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase(),
                        style: t.headlineMedium?.copyWith(color: AppColors.primary))
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: InkWell(
                  onTap: c.isSaving.value ? null : c.changePhoto,
                  child: const CircleAvatar(
                    radius: 17,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.camera_alt_rounded, size: 17, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Center(child: Text(p.email, style: t.bodyMedium)),
          Center(child: Text('Member since ${formatDate(p.createdAt, withTime: false)}', style: t.bodySmall)),
          const SizedBox(height: 18),
          AppSectionCard(
            icon: Icons.person_outline,
            title: 'Personal information',
            children: [
              Form(
                key: _formKey,
                child: Column(children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone number'),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return null;
                      return RegExp(r'^[0-9+\-\s]{7,20}$').hasMatch(s) ? null : 'Enter a valid phone number';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Delivery address'),
                  ),
                  const SizedBox(height: 16),
                  Obx(() => LoadingButton(label: 'Save changes', loading: c.isSaving.value, onPressed: _save)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            onTap: () => Get.to(() => const SellerApplicationScreen()),
            child: Row(children: [
              const Icon(Icons.storefront_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Become a seller', style: t.titleSmall),
                  Text('Apply to open your own store on Shopora', style: t.bodySmall),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
          const SizedBox(height: 14),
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
        ],
      );
    });
  }
}
