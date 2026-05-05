import 'package:flutter/material.dart';

import '../../services/auth_service_backend.dart';
import '../../services/product_order_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';

class AdminTicketsScreen extends StatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  State<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends State<AdminTicketsScreen> {
  late Future<List<Map<String, dynamic>>> _ticketsFuture;
  final Set<String> _processingTicketIds = <String>{};
  String _selectedTicketFilter = 'open';

  @override
  void initState() {
    super.initState();
    _ticketsFuture = ProductOrderServiceBackend.getAllIssueTicketsAdmin();
  }

  void _refresh() {
    setState(() {
      _ticketsFuture = ProductOrderServiceBackend.getAllIssueTicketsAdmin();
    });
  }

  Future<void> _openTicketEditor(Map<String, dynamic> ticket) async {
    final orderId = ticket['id']?.toString() ?? '';
    if (orderId.isEmpty) {
      return;
    }

    final result = await showDialog<_AdminTicketActionResult>(
      context: context,
      builder: (context) => _AdminTicketReplyDialog(
        orderId: orderId,
        currentReply: ticket['ticket_admin_reply']?.toString(),
        isClosed: (ticket['ticket_status']?.toString() ?? '') == 'closed',
      ),
    );

    if (result == null) {
      return;
    }

    setState(() {
      _processingTicketIds.add(orderId);
    });

    try {
      await ProductOrderServiceBackend.respondToIssueTicket(
        orderId: orderId,
        replyMessage: result.replyMessage,
        closeTicket: result.closeTicket,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.closeTicket
                ? 'Ticket updated and closed'
                : 'Reply sent to user inbox',
          ),
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingTicketIds.remove(orderId);
        });
      }
    }
  }

  String _formatDate(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      return 'Unknown date';
    }
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  Color _ticketStatusColor(String status) {
    switch (status) {
      case 'closed':
        return Colors.green.shade700;
      case 'answered':
        return Colors.blue.shade700;
      default:
        return AppColors.error;
    }
  }

  String _ticketStatusLabel(String status) {
    switch (status) {
      case 'closed':
        return 'CLOSED';
      case 'answered':
        return 'ANSWERED';
      default:
        return 'OPEN';
    }
  }

  List<Map<String, dynamic>> _filterTickets(List<Map<String, dynamic>> tickets) {
    if (_selectedTicketFilter == 'all') {
      return tickets;
    }

    if (_selectedTicketFilter == 'closed') {
      return tickets
          .where((ticket) => ticket['ticket_status']?.toString() == 'closed')
          .toList();
    }

    return tickets
        .where((ticket) => ticket['ticket_status']?.toString() != 'closed')
        .toList();
  }

  Widget _buildFilterChip({
    required String label,
    required String value,
  }) {
    final isSelected = _selectedTicketFilter == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTicketFilter = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryOrange : AppColors.orange10,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? AppColors.primaryOrange : AppColors.orange20,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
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
        title: const Text('Tickets'),
        backgroundColor: AppColors.primaryOrange,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _ticketsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _AdminTicketErrorState(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final tickets = snapshot.data ?? const [];
          if (tickets.isEmpty) {
            return const Center(child: Text('No tickets found.'));
          }

          final filteredTickets = _filterTickets(tickets);

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    _buildFilterChip(label: 'Open', value: 'open'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Closed', value: 'closed'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'All', value: 'all'),
                  ],
                ),
              ),
              Expanded(
                child: filteredTickets.isEmpty
                    ? Center(
                        child: Text(
                          _selectedTicketFilter == 'closed'
                              ? 'No closed tickets found.'
                              : _selectedTicketFilter == 'open'
                                  ? 'No open tickets found.'
                                  : 'No tickets found.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: filteredTickets.length,
                        itemBuilder: (context, index) {
                          final ticket = filteredTickets[index];
              final items = (ticket['items'] as List? ?? const [])
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList();
              final itemSummary = items
                  .map((item) =>
                      '${item['product_title'] ?? 'Product'} x${item['quantity'] ?? 0}')
                  .join(', ');
              final orderId = ticket['id']?.toString() ?? '';
              final ticketStatus = ticket['ticket_status']?.toString() ?? 'open';
              final statusColor = _ticketStatusColor(ticketStatus);
              final isBusy = _processingTicketIds.contains(orderId);
              final adminReply = ticket['ticket_admin_reply']?.toString().trim() ?? '';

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
                                  'Ticket for Order #$orderId',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (itemSummary.isNotEmpty)
                                  Text(
                                    itemSummary,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  'User: ${ticket['username'] ?? 'Unknown'}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  ticket['email']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: statusColor.withOpacity(0.25),
                              ),
                            ),
                            child: Text(
                              _ticketStatusLabel(ticketStatus),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.error),
                        ),
                        child: Text(
                          ticket['issue_message']
                                      ?.toString()
                                      .trim()
                                      .isNotEmpty ==
                                  true
                              ? ticket['issue_message'].toString()
                              : 'No issue description provided.',
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (adminReply.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Admin reply',
                                style: TextStyle(
                                  color: Colors.blue.shade800,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                adminReply,
                                style: TextStyle(
                                  color: Colors.blue.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Reported ${_formatDate(ticket['issue_reported_at'])}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Total: €${(ticket['total_amount'] ?? 0).toString()}',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      if (ticket['ticket_closed_at'] != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Closed ${_formatDate(ticket['ticket_closed_at'])}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed:
                              isBusy ? null : () => _openTicketEditor(ticket),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            foregroundColor: AppColors.textPrimary,
                          ),
                          icon: isBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.edit_outlined),
                          label: Text(
                            ticketStatus == 'closed' ? 'View / Edit' : 'Reply / Close',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AdminTicketActionResult {
  final String replyMessage;
  final bool closeTicket;

  const _AdminTicketActionResult({
    required this.replyMessage,
    required this.closeTicket,
  });
}

class _AdminTicketReplyDialog extends StatefulWidget {
  final String orderId;
  final String? currentReply;
  final bool isClosed;

  const _AdminTicketReplyDialog({
    required this.orderId,
    required this.currentReply,
    required this.isClosed,
  });

  @override
  State<_AdminTicketReplyDialog> createState() => _AdminTicketReplyDialogState();
}

class _AdminTicketReplyDialogState extends State<_AdminTicketReplyDialog> {
  late final TextEditingController _replyController;
  late bool _closeTicket;

  @override
  void initState() {
    super.initState();
    _replyController = TextEditingController(text: widget.currentReply ?? '');
    _closeTicket = widget.isClosed;
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  void _submit() {
    final reply = _replyController.text.trim();
    if (reply.isEmpty && !_closeTicket) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Write a reply or close the ticket'),
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      _AdminTicketActionResult(
        replyMessage: reply,
        closeTicket: _closeTicket,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Ticket for Order #${widget.orderId}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _replyController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Reply to user',
                hintText: 'Explain the update, replacement, refund, or next step',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _closeTicket,
              onChanged: (value) {
                setState(() {
                  _closeTicket = value ?? false;
                });
              },
              contentPadding: EdgeInsets.zero,
              title: const Text('Close ticket after this update'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            foregroundColor: AppColors.textPrimary,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AdminTicketErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _AdminTicketErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Failed to load tickets',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
              ),
              child: const Text(
                'Retry',
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
