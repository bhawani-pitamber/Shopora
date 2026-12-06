import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/image_helper.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/product.dart';
import '../controllers/seller_product_controller.dart';

/// Add a new product, or edit [product] when provided.
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, this.product});
  final Product? product;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final c = Get.find<SellerProductController>();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late String _category;
  PickedImage? _image;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _desc = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p == null ? '' : p.price.toStringAsFixed(0));
    _stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    _category = AppConstants.categories.contains(p?.category) ? p!.category : AppConstants.categories.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEdit && _image == null) {
      Ui.error('Please add a product image.');
      return;
    }
    final price = double.parse(_price.text.trim());
    final stock = int.parse(_stock.text.trim());

    final ok = _isEdit
        ? await c.edit(
            product: widget.product!,
            name: _name.text,
            description: _desc.text,
            price: price,
            category: _category,
            stock: stock,
            newImage: _image,
          )
        : await c.add(
            name: _name.text,
            description: _desc.text,
            price: price,
            category: _category,
            stock: stock,
            image: _image!,
          );
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit product' : 'Add product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InkWell(
              onTap: () async {
                final img = await pickImage();
                if (img != null) setState(() => _image = img);
              },
              child: Container(
                height: 190,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                  image: _image != null
                      ? DecorationImage(image: MemoryImage(_image!.bytes), fit: BoxFit.cover)
                      : null,
                ),
                child: _image != null
                    ? null
                    : _isEdit && widget.product!.imageUrl.isNotEmpty
                        ? NetImage(widget.product!.imageUrl, radius: 20, width: double.infinity, height: 190)
                        : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 44, color: AppColors.primary),
                            SizedBox(height: 6),
                            Text('Tap to add product image', style: TextStyle(color: AppColors.primary)),
                          ]),
              ),
            ),
            if (_isEdit)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Tap the image to replace it', style: t.bodySmall, textAlign: TextAlign.center),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Product name'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter a product name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (v) => (v == null || v.trim().length < 10) ? 'Description must be at least 10 characters' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Price (Rs.)'),
                  validator: (v) {
                    final n = double.tryParse(v?.trim() ?? '');
                    return (n == null || n <= 0) ? 'Enter a valid price' : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock'),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    return (n == null || n < 0) ? 'Enter valid stock' : null;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: AppConstants.categories
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            if (_isEdit && widget.product!.isApproved)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Changing the name, description, category or image sends the product back for admin approval. Price and stock changes apply immediately.',
                  style: t.bodySmall,
                ),
              ),
            const SizedBox(height: 20),
            Obx(() => LoadingButton(
                  label: _isEdit ? 'Save changes' : 'Submit for approval',
                  loading: c.isSaving.value,
                  onPressed: _submit,
                )),
          ],
        ),
      ),
    );
  }
}
