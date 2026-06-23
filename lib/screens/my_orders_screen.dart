import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product_order.dart';
import '../services/product_order_service_backend.dart';
import '../theme/app_colors.dart';
import '../utils/currency_formatter.dart';
import 'messages_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<ProductOrder> _orders = [];
  final Set<String> _processingOrderIds = <String>{};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      final orders = await ProductOrderServiceBackend.getMyOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  bool _canConfirmOrderReceipt(ProductOrder order) {
    final status = order.status.toLowerCase();
    return status != 'completed' && status != 'issue_reported';
  }

  bool _canReportOrderIssue(ProductOrder order) {
    final status = order.status.toLowerCase();
    return status != 'completed' && status != 'issue_reported';
  }

  Future<void> _confirmOrderReceipt(ProductOrder order) async {
    setState(() {
      _processingOrderIds.add(order.id);
    });

    try {
      await ProductOrderServiceBackend.confirmReceived(order.id);
      await _loadOrders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order #${order.id} confirmed as received'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingOrderIds.remove(order.id);
        });
      }
    }
  }

  Future<void> _openOrderIssueDialog(ProductOrder order) async {
    final issueMessage = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _OrderIssueDialog(orderId: order.id),
    );

    if ((issueMessage ?? '').trim().isEmpty) return;

    setState(() {
      _processingOrderIds.add(order.id);
    });

    try {
      await ProductOrderServiceBackend.reportIssue(
        orderId: order.id,
        issueMessage: issueMessage!.trim(),
      );
      await _loadOrders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Issue ticket opened for order #${order.id}'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingOrderIds.remove(order.id);
        });
      }
    }
  }

  String _formatShortDateTime(DateTime? value) {
    if (value == null) return 'Unknown date';
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  Future<void> _openMessagesInbox() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const MessagesScreen()),
    );
  }

  bool _hasSupportUpdate(ProductOrder order) {
    return (order.ticketAdminReply ?? '').trim().isNotEmpty ||
        order.ticketStatus.toLowerCase() == 'closed';
  }

  List<String> _trackingSteps(ProductOrder order) {
    final status = order.status.toLowerCase();
    if (status == 'completed') {
      return const ['processing', 'packing', 'shipped', 'delivered'];
    }
    return const ['processing', 'packing', 'shipped', 'delivered'];
  }

  int _trackingIndex(ProductOrder order) {
    final status = order.status.toLowerCase();
    switch (status) {
      case 'packing':
        return 1;
      case 'shipped':
        return 2;
      case 'delivered':
      case 'completed':
        return 3;
      case 'issue_reported':
        return 2;
      case 'processing':
      case 'pending':
      default:
        return 0;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'processing':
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

  Widget _buildTracking(ProductOrder order) {
    final activeIndex = _trackingIndex(order);
    final steps = _trackingSteps(order);

    return Row(
      children: steps.asMap().entries.map((entry) {
        final index = entry.key;
        final step = entry.value;
        final isDone = index <= activeIndex;
        final isLast = index == steps.length - 1;
        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone ? AppColors.primaryOrange : AppColors.white,
                      border: Border.all(
                        color: isDone
                            ? AppColors.primaryOrange
                            : AppColors.orange20,
                      ),
                    ),
                    child: Icon(
                      isDone ? Icons.check : Icons.local_shipping_outlined,
                      size: 16,
                      color: isDone ? AppColors.white : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 64,
                    child: Text(
                      _statusLabel(step),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDone
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontSize: 10,
                        fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 22),
                    color: index < activeIndex
                        ? AppColors.primaryOrange
                        : AppColors.orange20,
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSupportUpdateCard(ProductOrder order) {
    final isClosed = order.ticketStatus.toLowerCase() == 'closed';
    final reply = (order.ticketAdminReply ?? '').trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isClosed ? Colors.green.shade50 : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isClosed ? Colors.green.shade200 : Colors.blue.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isClosed ? Icons.task_alt : Icons.support_agent,
                color: isClosed ? Colors.green.shade700 : Colors.blue.shade700,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                isClosed ? 'Support Update: Ticket Closed' : 'Support Update',
                style: TextStyle(
                  color:
                      isClosed ? Colors.green.shade800 : Colors.blue.shade800,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (reply.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              reply,
              style: TextStyle(
                color: isClosed ? Colors.green.shade900 : Colors.blue.shade900,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            isClosed
                ? 'Closed on ${_formatShortDateTime(order.ticketClosedAt)}'
                : 'Last update ${_formatShortDateTime(order.ticketAdminRepliedAt)}',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _openMessagesInbox,
            icon: const Icon(Icons.notifications_outlined, size: 18),
            label: const Text('View Messages'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCodeChip({
    required String label,
    required String code,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _copyReviewCode(label, code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: AppColors.textMuted, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              code,
              style: const TextStyle(
                color: AppColors.primaryOrange,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Tap to copy',
              style: TextStyle(color: AppColors.textMuted, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyReviewCode(String label, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label code copied'),
        backgroundColor: AppColors.primaryOrange,
      ),
    );
  }

  Widget _buildOrderCard(ProductOrder order) {
    final isProcessing = _processingOrderIds.contains(order.id);
    final itemSummary = order.items
        .map((item) => '${item.productTitle} x${item.quantity}')
        .join(', ');
    final paymentLabel =
        order.paymentMethod == 'cash_on_delivery' ? 'Cash on Delivery' : 'Card';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  itemSummary.isEmpty ? 'Order #${order.id}' : itemSummary,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(_statusLabel(order.status)),
                backgroundColor: AppColors.white,
                side: BorderSide(color: AppColors.primaryOrange),
                labelStyle: const TextStyle(
                  color: AppColors.primaryOrange,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTracking(order),
          const SizedBox(height: 14),
          Text(
            'Payment: $paymentLabel',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          if ((order.shippingMethod ?? '').isNotEmpty ||
              (order.shippingCountry ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Shipping: ${order.shippingMethod ?? 'Standard'} - ${order.shippingCountry ?? 'Unknown'}',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
          if ((order.issueMessage ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.error),
              ),
              child: Text(
                'Issue ticket: ${order.issueMessage}',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (_hasSupportUpdate(order)) ...[
            const SizedBox(height: 10),
            _buildSupportUpdateCard(order),
          ],
          if (order.items.any((item) =>
              (item.reviewVerificationCode ?? '').trim().isNotEmpty)) ...[
            const SizedBox(height: 12),
            Text(
              'Review codes',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: order.items
                  .where((item) =>
                      (item.reviewVerificationCode ?? '').trim().isNotEmpty)
                  .map(
                    (item) => _buildReviewCodeChip(
                      label: item.productTitle,
                      code: item.reviewVerificationCode!,
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          if (_canConfirmOrderReceipt(order) || _canReportOrderIssue(order))
            Row(
              children: [
                if (_canConfirmOrderReceipt(order))
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () => _confirmOrderReceipt(order),
                      icon: isProcessing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: const Text('Confirm Received'),
                    ),
                  ),
                if (_canConfirmOrderReceipt(order) &&
                    _canReportOrderIssue(order))
                  const SizedBox(width: 12),
                if (_canReportOrderIssue(order))
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () => _openOrderIssueDialog(order),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: BorderSide(color: AppColors.error),
                      ),
                      icon: const Icon(Icons.support_agent_outlined),
                      label: const Text('Open Issue'),
                    ),
                  ),
              ],
            )
          else if (order.status.toLowerCase() == 'completed')
            Text(
              'Received confirmed',
              style: TextStyle(
                color: AppColors.primaryOrange,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _OrderMetric(
                label: 'Items',
                value:
                    '${order.items.fold<int>(0, (sum, item) => sum + item.quantity)}',
              ),
              _OrderMetric(
                label: 'Total',
                value: CurrencyFormatter.formatEur2Decimals(order.totalAmount),
                highlight: true,
              ),
              _OrderMetric(
                label: 'Ordered',
                value: '${order.createdAt.day}/${order.createdAt.month}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadOrders,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 80),
            Icon(Icons.local_shipping_outlined,
                size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'No product orders yet',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'My Orders',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          ..._orders.map(_buildOrderCard),
        ],
      ),
    );
  }
}

class _OrderMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _OrderMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
        Text(
          value,
          style: TextStyle(
            color: highlight ? AppColors.primaryOrange : AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: highlight ? 14 : 12,
          ),
        ),
      ],
    );
  }
}

class _OrderIssueDialog extends StatefulWidget {
  final String orderId;

  const _OrderIssueDialog({required this.orderId});

  @override
  State<_OrderIssueDialog> createState() => _OrderIssueDialogState();
}

class _OrderIssueDialogState extends State<_OrderIssueDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(
        'Open Issue Ticket',
        style: TextStyle(color: AppColors.textPrimary),
      ),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: 'Example: package never arrived or item arrived broken',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final issueMessage = _controller.text.trim();
            if (issueMessage.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter the issue details'),
                  backgroundColor: AppColors.error,
                ),
              );
              return;
            }
            Navigator.pop(context, issueMessage);
          },
          child: const Text('Open Ticket'),
        ),
      ],
    );
  }
}
