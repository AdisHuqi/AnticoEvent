import 'package:flutter/material.dart';
import '../../services/auth_service_backend.dart';
import '../../services/product_order_service_backend.dart';
import '../../theme/app_colors.dart';
import '../../utils/currency_formatter.dart';
import 'admin_access_denied.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const _statuses = ['processing', 'packing', 'shipped', 'delivered'];

  late Future<List<Map<String, dynamic>>> _ordersFuture;
  final Set<String> _updatingOrderIds = <String>{};

  @override
  void initState() {
    super.initState();
    _ordersFuture = ProductOrderServiceBackend.getAllOrdersAdmin();
  }

  void _refresh() {
    setState(() {
      _ordersFuture = ProductOrderServiceBackend.getAllOrdersAdmin();
    });
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'processing':
      case 'pending':
        return 'Processing';
      case 'packing':
        return 'Packing';
      case 'shipped':
        return 'Shipped';
      case 'delivered':
        return 'Delivered';
      case 'completed':
        return 'Received';
      case 'issue_reported':
        return 'Issue Reported';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
      case 'completed':
        return Colors.green.shade700;
      case 'shipped':
        return Colors.blue.shade700;
      case 'packing':
        return Colors.purple.shade700;
      case 'issue_reported':
        return AppColors.error;
      default:
        return AppColors.primaryOrange;
    }
  }

  Future<void> _updateStatus({
    required String orderId,
    required String status,
  }) async {
    setState(() {
      _updatingOrderIds.add(orderId);
    });

    try {
      await ProductOrderServiceBackend.updateOrderStatusAdmin(
        orderId: orderId,
        status: status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order #$orderId moved to ${_statusLabel(status)}'),
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _updatingOrderIds.remove(orderId);
        });
      }
    }
  }

  String _formatDate(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'Unknown date';
    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Widget _buildTracking(Map<String, dynamic> order) {
    final currentStatus = (order['status']?.toString() ?? 'processing')
        .toLowerCase()
        .replaceAll('pending', 'processing')
        .replaceAll('completed', 'delivered');
    final activeIndex =
        _statuses.indexOf(currentStatus).clamp(0, _statuses.length - 1);

    return Row(
      children: _statuses.asMap().entries.map((entry) {
        final index = entry.key;
        final status = entry.value;
        final active = index <= activeIndex;
        return Expanded(
          child: Column(
            children: [
              Icon(
                active ? Icons.check_circle : Icons.radio_button_unchecked,
                color: active ? AppColors.primaryOrange : AppColors.textMuted,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                _statusLabel(status),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? AppColors.textPrimary : AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['id']?.toString() ?? '';
    final rawStatus = order['status']?.toString() ?? 'processing';
    final editableStatus = rawStatus == 'pending'
        ? 'processing'
        : rawStatus == 'completed'
            ? 'delivered'
            : rawStatus;
    final statusColor = _statusColor(rawStatus);
    final isBusy = _updatingOrderIds.contains(orderId);
    final items = (order['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final itemSummary = items
        .map((item) =>
            '${item['product_title'] ?? 'Product'} x${item['quantity'] ?? 0}')
        .join(', ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #$orderId',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(itemSummary.isEmpty ? 'No items' : itemSummary),
                      const SizedBox(height: 6),
                      Text(
                        'User: ${order['username'] ?? 'Unknown'} - ${order['email'] ?? ''}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withOpacity(0.25)),
                  ),
                  child: Text(
                    _statusLabel(rawStatus),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildTracking(order),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Shipping: ${order['shipping_method'] ?? 'Standard'} - ${order['shipping_country'] ?? 'Unknown'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  CurrencyFormatter.formatEur2Decimals(
                    _toDouble(order['total_amount']),
                  ),
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Ordered: ${_formatDate(order['created_at'])}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _statuses.contains(editableStatus) ? editableStatus : null,
              decoration: const InputDecoration(
                labelText: 'Tracking status',
                border: OutlineInputBorder(),
              ),
              items: _statuses
                  .map(
                    (status) => DropdownMenuItem(
                      value: status,
                      child: Text(_statusLabel(status)),
                    ),
                  )
                  .toList(),
              onChanged: isBusy
                  ? null
                  : (status) {
                      if (status == null || status == rawStatus) return;
                      _updateStatus(orderId: orderId, status: status);
                    },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();
    if (!authService.isAdmin) {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Orders'),
        backgroundColor: AppColors.primaryOrange,
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          final orders = snapshot.data ?? const [];
          if (orders.isEmpty) {
            return const Center(child: Text('No product orders found.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) => _buildOrderCard(orders[index]),
          );
        },
      ),
    );
  }
}
