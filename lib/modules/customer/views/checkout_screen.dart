import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/cart_item.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/customer_profile_controller.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.items, this.isBuyNow = false});
  final List<CartItem> items;
  final bool isBuyNow;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  late final CheckoutController checkout = Get.put(CheckoutController());

  double get _subtotal => widget.items.fold(0.0, (s, i) => s + i.lineTotal);
  double get _fee => AppConstants.deliveryFeeFor(_subtotal);

  @override
  void initState() {
    super.initState();
    final p = Get.find<CustomerProfileController>().profile.value;
    _name.text = p?.name ?? '';
    _phone.text = p?.phone ?? '';
    _address.text = p?.address ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await Ui.confirm(
      title: 'Place order',
      message: 'Confirm your order of ${money(_subtotal + _fee)} (Cash on Delivery)?',
      confirmText: 'Place order',
    );
    if (!ok) return;

    final orderId = await checkout.placeOrder(
      items: widget.items,
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      notes: _notes.text.trim(),
      clearCart: !widget.isBuyNow,
    );
    if (orderId != null) {
      Get.off(() => OrderSuccessScreen(orderId: orderId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Delivery details', style: t.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Contact number', prefixIcon: Icon(Icons.phone_outlined)),
              validator: (v) => RegExp(r'^[0-9+\-\s]{7,20}$').hasMatch(v?.trim() ?? '')
                  ? null
                  : 'Enter a valid phone number',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Delivery address', prefixIcon: Icon(Icons.location_on_outlined)),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Enter your full delivery address'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 2,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'Order notes (optional)', prefixIcon: Icon(Icons.notes_rounded)),
            ),
            const SectionTitle('Payment method'),
            AppCard(
              child: Row(children: [
                const Icon(Icons.payments_outlined, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('Cash on Delivery (COD)', style: t.titleSmall)),
                const Icon(Icons.check_circle_rounded, color: AppColors.primary),
              ]),
            ),
            const SectionTitle('Order summary'),
            AppCard(
              child: Column(
                children: [
                  for (final i in widget.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        NetImage(i.product?.imageUrl ?? '', width: 48, height: 48, radius: 10),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.product?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                              Text('${money(i.product?.price ?? 0)} × ${i.quantity}', style: t.bodySmall),
                            ],
                          ),
                        ),
                        Text(money(i.lineTotal), style: t.titleSmall),
                      ]),
                    ),
                  const Divider(),
                  KeyValueRow('Subtotal', money(_subtotal)),
                  KeyValueRow('Delivery fee', _fee == 0 ? 'Free' : money(_fee)),
                  const Divider(),
                  KeyValueRow('Total', money(_subtotal + _fee), bold: true),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'This is a COD order request. The seller confirms current stock and the final price before fulfillment.',
              style: t.bodySmall,
            ),
            const SizedBox(height: 16),
            Obx(() => LoadingButton(
                  label: 'Place order',
                  icon: Icons.check_circle_outline_rounded,
                  loading: checkout.isPlacing.value,
                  onPressed: _place,
                )),
          ],
        ),
      ),
    );
  }
}
