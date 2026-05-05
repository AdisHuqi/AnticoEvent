import 'package:flutter/material.dart';

import '../../services/auth_service_backend.dart';
import '../../services/review_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';

class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  late Future<List<Map<String, dynamic>>> _reviewsFuture;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _reviewsFuture = ReviewServiceBackend.getAllReviewsAdmin();
  }

  void _refresh() {
    setState(() {
      _reviewsFuture = ReviewServiceBackend.getAllReviewsAdmin();
    });
  }

  bool _matchesSelectedFilter(Map<String, dynamic> review) {
    switch (_selectedFilter) {
      case 'product':
        return ReviewServiceBackend.getAdminReviewType(review) == 'Product';
      case 'event':
        return ReviewServiceBackend.getAdminReviewType(review) == 'Event';
      default:
        return true;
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

  Future<void> _toggleVisibility(Map<String, dynamic> review) async {
    final reviewId = review['id']?.toString() ?? '';
    if (reviewId.isEmpty) {
      return;
    }

    final currentlyHidden = ReviewServiceBackend.isReviewHidden(review);
    try {
      await ReviewServiceBackend.setReviewVisibilityAdmin(
        reviewId: reviewId,
        isHidden: !currentlyHidden,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(currentlyHidden ? 'Review is now visible' : 'Review hidden'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _deleteReview(Map<String, dynamic> review) async {
    final reviewId = review['id']?.toString() ?? '';
    if (reviewId.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Review'),
            content: const Text('Delete this review permanently?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    try {
      await ReviewServiceBackend.deleteReviewAdmin(reviewId);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review deleted'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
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
        title: const Text('Manage Reviews'),
        backgroundColor: AppColors.primaryOrange,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _reviewsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final reviews = snapshot.data ?? const [];
          if (reviews.isEmpty) {
            return const Center(child: Text('No reviews found.'));
          }

          final filteredReviews =
              reviews.where(_matchesSelectedFilter).toList(growable: false);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ReviewFilterChip(
                    label: 'All',
                    selected: _selectedFilter == 'all',
                    onSelected: () {
                      setState(() {
                        _selectedFilter = 'all';
                      });
                    },
                  ),
                  _ReviewFilterChip(
                    label: 'Product Reviews',
                    selected: _selectedFilter == 'product',
                    onSelected: () {
                      setState(() {
                        _selectedFilter = 'product';
                      });
                    },
                  ),
                  _ReviewFilterChip(
                    label: 'Event Reviews',
                    selected: _selectedFilter == 'event',
                    onSelected: () {
                      setState(() {
                        _selectedFilter = 'event';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                filteredReviews.isEmpty
                    ? 'No reviews match the selected filter.'
                    : '${filteredReviews.length} review${filteredReviews.length == 1 ? '' : 's'} shown',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              ...filteredReviews.map((review) {
                final type = ReviewServiceBackend.getAdminReviewType(review);
                final itemTitle =
                    ReviewServiceBackend.getAdminReviewItemTitle(review);
                final username =
                    review['username']?.toString().trim().isNotEmpty == true
                        ? review['username'].toString()
                        : 'Unknown user';
                final comment = review['comment']?.toString() ?? '';
                final rating = review['rating']?.toString() ?? '-';
                final hidden = ReviewServiceBackend.isReviewHidden(review);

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
                                    itemTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _InfoChip(
                                        label: type,
                                        color: AppColors.primaryOrange,
                                      ),
                                      _InfoChip(
                                        label: 'Rating $rating/5',
                                        color: AppColors.textPrimary,
                                      ),
                                      _InfoChip(
                                        label: hidden ? 'Hidden' : 'Visible',
                                        color: hidden
                                            ? AppColors.error
                                            : AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'toggle_visibility') {
                                  _toggleVisibility(review);
                                } else if (value == 'delete') {
                                  _deleteReview(review);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'toggle_visibility',
                                  child: Text(hidden ? 'Unhide' : 'Hide'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          comment.isEmpty ? 'No comment provided.' : comment,
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'By $username',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _formatDate(review['created_at']),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _ReviewFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primaryOrange.withOpacity(0.14),
      side: BorderSide(
        color: selected
            ? AppColors.primaryOrange
            : AppColors.textMuted.withOpacity(0.25),
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.primaryOrange : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color color;

  const _InfoChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Failed to load reviews',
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
