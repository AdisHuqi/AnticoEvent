import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/auth_service_backend.dart';
import '../../services/product_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';

class AdminProductFormScreen extends StatefulWidget {
  final Product? product;

  const AdminProductFormScreen({super.key, this.product});

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _coinPriceController;
  late final TextEditingController _categoryController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _stockController;

  bool _isLoading = false;
  String _error = '';

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _titleController = TextEditingController(text: product?.name ?? '');
    _descriptionController =
        TextEditingController(text: product?.description ?? '');
    _priceController = TextEditingController(
      text: product != null ? product.price.toStringAsFixed(2) : '',
    );
    _coinPriceController = TextEditingController();
    _categoryController =
        TextEditingController(text: product?.category ?? 'General');
    _imageUrlController = TextEditingController(text: product?.imageUrl ?? '');
    _stockController =
        TextEditingController(text: product?.stock.toString() ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _coinPriceController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = '';
      _isLoading = true;
    });

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final coinPrice = int.tryParse(_coinPriceController.text.trim());
    final category = _categoryController.text.trim();
    final imageUrl = _imageUrlController.text.trim();
    final stock = int.tryParse(_stockController.text.trim());

    if (title.isEmpty || description.isEmpty || price == null || price < 0) {
      setState(() {
        _error = 'Please fill in all required fields.';
        _isLoading = false;
      });
      return;
    }

    try {
      final success = _isEditing
          ? await ProductServiceBackend.updateProduct(
              productId: widget.product!.id,
              title: title,
              description: description,
              price: price,
              coinPrice: coinPrice,
              category: category.isEmpty ? null : category,
              imageUrl: imageUrl.isEmpty ? null : imageUrl,
              stock: stock,
            )
          : await ProductServiceBackend.createProduct(
              title: title,
              description: description,
              price: price,
              coinPrice: coinPrice,
              category: category.isEmpty ? null : category,
              imageUrl: imageUrl.isEmpty ? null : imageUrl,
              stock: stock,
            );

      if (success && mounted) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _error = 'Failed to save product.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();
    if (!authService.isAdmin) {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'Create Product'),
        backgroundColor: AppColors.primaryOrange,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _Field(label: 'Title', controller: _titleController),
            _Field(label: 'Description', controller: _descriptionController),
            _Field(
              label: 'Price',
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            _Field(
              label: 'Coin Price (optional)',
              controller: _coinPriceController,
              keyboardType: TextInputType.number,
            ),
            _Field(label: 'Category', controller: _categoryController),
            _Field(
                label: 'Image URL or Asset Path',
                controller: _imageUrlController),
            _Field(
              label: 'Stock',
              controller: _stockController,
              keyboardType: TextInputType.number,
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_error, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Save Product' : 'Create Product',
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _Field(
      {required this.label, required this.controller, this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
