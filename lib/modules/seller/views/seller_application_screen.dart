import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../customer/controllers/customer_profile_controller.dart';
import '../controllers/seller_application_controller.dart';

class SellerApplicationScreen extends StatefulWidget {
  const SellerApplicationScreen({super.key});

  @override
  State<SellerApplicationScreen> createState() => _SellerApplicationScreenState();
}

class _SellerApplicationScreenState extends State<SellerApplicationScreen> {
  final c = Get.put(SellerApplicationController());
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _store = TextEditingController();
  final _desc = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  PickedImage? _logo;
  bool _resubmitting = false;

  @override
  void initState() {
    super.initState();
    final p = Get.find<CustomerProfileController>().profile.value;
    _fullName.text = p?.name ?? '';
    _phone.text = p?.phone ?? '';
    _address.text = p?.address ?? '';
  }

  @override
  void dispose() {
    for (final x in [_fullName, _store, _desc, _phone, _address]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await c.submit(
      fullName: _fullName.text,
      storeName: _store.text,
      description: _desc.text,
      phone: _phone.text,
      address: _address.text,
      logo: _logo,
    );
    if (ok && mounted) setState(() => _resubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final email = Get.find<CustomerProfileController>().profile.value?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Become a seller')),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        final app = c.application.value;

        if (app != null && !_resubmitting) {
          final color = app.isApproved
              ? AppColors.success
              : app.isRejected
                  ? AppColors.error
                  : AppColors.warning;
          return ListView(padding: const EdgeInsets.all(20), children: [
            const SizedBox(height: 10),
            Icon(
              app.isApproved
                  ? Icons.verified_rounded
                  : app.isRejected
                      ? Icons.cancel_rounded
                      : Icons.hourglass_top_rounded,
              size: 80,
              color: color,
            ),
            const SizedBox(height: 14),
            Center(child: StatusBadge(status: capitalize(app.status))),
            const SizedBox(height: 12),
            Text(
              app.isApproved
                  ? 'Your store "${app.storeName}" is approved!'
                  : app.isRejected
                      ? 'Your application was not approved'
                      : 'Your application is under review',
              textAlign: TextAlign.center,
              style: t.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              app.isApproved
                  ? 'You can now open your seller dashboard and start listing products.'
                  : app.isRejected
                      ? 'Reason: ${app.rejectionReason.isEmpty ? 'Not specified' : app.rejectionReason}'
                      : 'We will notify you as soon as an admin reviews it. This page updates live.',
              textAlign: TextAlign.center,
              style: t.bodyMedium,
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(children: [
                KeyValueRow('Store', app.storeName),
                KeyValueRow('Phone', app.phone),
                KeyValueRow('Address', app.address),
                KeyValueRow('Submitted', formatDate(app.createdAt)),
              ]),
            ),
            const SizedBox(height: 20),
            if (app.isApproved)
              LoadingButton(
                label: 'Open seller dashboard',
                icon: Icons.dashboard_outlined,
                onPressed: c.openSellerDashboard,
              ),
            if (app.isRejected)
              LoadingButton(
                label: 'Edit and re-apply',
                onPressed: () => setState(() {
                  _resubmitting = true;
                  _store.text = app.storeName;
                  _desc.text = app.description;
                }),
              ),
          ]);
        }

        return Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Tell us about your store', style: t.titleMedium),
            const SizedBox(height: 4),
            Text('An admin will review your application before you can sell.', style: t.bodyMedium),
            const SizedBox(height: 16),
            Center(
              child: InkWell(
                onTap: () async {
                  final img = await pickImage();
                  if (img != null) setState(() => _logo = img);
                },
                child: Container(
                  height: 96,
                  width: 96,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(24),
                    image: _logo == null
                        ? null
                        : DecorationImage(image: MemoryImage(_logo!.bytes), fit: BoxFit.cover),
                  ),
                  child: _logo == null
                      ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                          SizedBox(height: 4),
                          Text('Logo (optional)', style: TextStyle(fontSize: 10, color: AppColors.primary)),
                        ])
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _fullName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: email,
              readOnly: true,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _store,
              decoration: const InputDecoration(labelText: 'Store name'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Store name must be at least 3 characters' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Store description'),
              validator: (v) => (v == null || v.trim().length < 10) ? 'Please describe your store (min 10 characters)' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number'),
              validator: (v) => RegExp(r'^[0-9+\-\s]{7,20}$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid phone number',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Store address'),
              validator: (v) => (v == null || v.trim().length < 8) ? 'Enter your store address' : null,
            ),
            const SizedBox(height: 20),
            Obx(() => LoadingButton(
                  label: 'Submit application',
                  loading: c.isSubmitting.value,
                  onPressed: _submit,
                )),
          ]),
        );
      }),
    );
  }
}
