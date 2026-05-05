import 'package:flutter/material.dart';

import '../../services/auth_service_backend.dart';
import '../../services/reward_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';

class AdminRewardFormScreen extends StatefulWidget {
  final Map<String, dynamic>? reward;

  const AdminRewardFormScreen({super.key, this.reward});

  @override
  State<AdminRewardFormScreen> createState() => _AdminRewardFormScreenState();
}

class _AdminRewardFormScreenState extends State<AdminRewardFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _coinsController;
  late final TextEditingController _discountController;
  late final TextEditingController _productIdController;

  bool _isLoading = false;
  String _error = '';

  bool get _isEditing => widget.reward != null;

  @override
  void initState() {
    super.initState();
    final reward = widget.reward;
    _titleController =
        TextEditingController(text: reward?['title']?.toString() ?? '');
    _descriptionController = TextEditingController(
      text: reward?['description']?.toString() ?? '',
    );
    _coinsController = TextEditingController(
      text: reward?['coins_required']?.toString() ?? '',
    );
    _discountController = TextEditingController(
      text: reward?['discount_percent']?.toString() ?? '',
    );
    _productIdController = TextEditingController(
      text: reward?['product_id']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _coinsController.dispose();
    _discountController.dispose();
    _productIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = '';
      _isLoading = true;
    });

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final coinsRequired = int.tryParse(_coinsController.text.trim());
    final discountPercent = int.tryParse(_discountController.text.trim());
    final productId = _productIdController.text.trim();

    if (title.isEmpty ||
        description.isEmpty ||
        coinsRequired == null ||
        coinsRequired < 0) {
      setState(() {
        _error = 'Please fill in all required fields.';
        _isLoading = false;
      });
      return;
    }

    try {
      final success = _isEditing
          ? await RewardServiceBackend.updateReward(
              rewardId: widget.reward!['id'].toString(),
              title: title,
              description: description,
              coinsRequired: coinsRequired,
              imageUrl: null,
              discountPercent: discountPercent,
              productId: productId.isEmpty ? null : productId,
            )
          : await RewardServiceBackend.createReward(
              title: title,
              description: description,
              coinsRequired: coinsRequired,
              imageUrl: null,
              discountPercent: discountPercent,
              productId: productId.isEmpty ? null : productId,
            );

      if (success && mounted) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _error = 'Failed to save reward.';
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
        title: Text(_isEditing ? 'Edit Reward' : 'Create Reward'),
        backgroundColor: AppColors.primaryOrange,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _Field(label: 'Title', controller: _titleController),
            _Field(label: 'Description', controller: _descriptionController),
            _Field(
              label: 'Coins Required',
              controller: _coinsController,
              keyboardType: TextInputType.number,
            ),
            _Field(
              label: 'Discount % (optional)',
              controller: _discountController,
              keyboardType: TextInputType.number,
            ),
            _Field(
                label: 'Product ID (optional)',
                controller: _productIdController),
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
                        _isEditing ? 'Save Reward' : 'Create Reward',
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
