import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/booking.dart';
import '../models/event.dart';
import '../models/product.dart';
import '../models/reward.dart';
import '../services/auth_service_backend.dart';
import '../services/review_service_backend.dart';
import '../providers/currency_provider.dart';
import 'cinema_seat_selection_screen.dart';
import 'stadium_seat_selection_screen.dart';
import '../theme/app_colors.dart';
import '../utils/ticket_reward_utils.dart';
import '../widgets/app_image.dart';
import '../widgets/ticket_checkout_notice.dart';
import '../widgets/ticket_checkout_widgets.dart';
import '../utils/guest_action_guard.dart';

/// EventDetailsScreen - Shows full event details and booking interface
class EventDetailsScreen extends StatefulWidget {
  final Event event;
  final double ticketRewardPercent;
  final bool singleFreeTicketReward;
  final bool vipOnlyReward;
  final String? rewardLabel;
  final Future<void> Function()? onRewardConsumed;

  const EventDetailsScreen({
    super.key,
    required this.event,
    this.ticketRewardPercent = 0,
    this.singleFreeTicketReward = false,
    this.vipOnlyReward = false,
    this.rewardLabel,
    this.onRewardConsumed,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  // For quantity-based bookings (festivals)
  late int _ticketsToBook;
  late final TextEditingController _studentIdController;
  String _selectedFestivalTicketType = 'standard';
  final _authService = AuthServiceBackend();

  // For seat-based bookings (sports/cinema)
  final List<SeatSelection> _selectedSeats = [];
  late List<Review> _reviews;
  bool _isLoadingReviews = true;
  bool _isLoadingReviewEligibility = true;
  ReviewEligibility? _reviewEligibility;

  @override
  void initState() {
    super.initState();
    _ticketsToBook = 1;
    _studentIdController = TextEditingController();
    if (widget.vipOnlyReward && _hasVipFestivalOption) {
      _selectedFestivalTicketType = 'vip';
    }
    _reviews = [];
    _loadReviews();
    _loadReviewEligibility();
  }

  @override
  void dispose() {
    _studentIdController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dateTime) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatTicketPriceLabel(double price) {
    if (price <= 0) {
      return 'Free';
    }
    return CurrencyProvider.formatPrice(price, widget.event.currency);
  }

  bool get _hasVipFestivalOption =>
      widget.event.vipOffer != null || widget.event.vipPrice != null;

  bool get _hasStudentFestivalOption => widget.event.studentPrice != null;

  bool get _isStudentFestivalTicket => _selectedFestivalTicketType == 'student';

  bool get _isVipFestivalTicket => _selectedFestivalTicketType == 'vip';

  double get _ticketRewardPercent =>
      widget.ticketRewardPercent.clamp(0, 100).toDouble();

  bool get _hasSingleFreeTicketReward => widget.singleFreeTicketReward;

  bool get _hasVipOnlyReward => widget.vipOnlyReward;

  bool get _hasLockedTicketReward =>
      _ticketRewardPercent > 0 || _hasSingleFreeTicketReward;

  double _currentFestivalBaseTicketPrice() {
    if (_isStudentFestivalTicket) {
      return widget.event.studentPrice ?? widget.event.price;
    }
    if (_isVipFestivalTicket) {
      return widget.event.vipPrice ?? (widget.event.price * 2);
    }
    return widget.event.price;
  }

  double _festivalDiscountAmount(
    int ticketCount, {
    double? ticketRewardPercent,
    bool? singleFreeTicketReward,
  }) {
    final basePrice = _currentFestivalBaseTicketPrice();
    final subtotal = basePrice * ticketCount;
    if (subtotal <= 0) {
      return 0;
    }

    final hasSingleFreeTicketReward =
        singleFreeTicketReward ?? _hasSingleFreeTicketReward;
    if (hasSingleFreeTicketReward) {
      return basePrice.clamp(0.0, subtotal);
    }

    final resolvedTicketRewardPercent =
        (ticketRewardPercent ?? _ticketRewardPercent).clamp(0, 100).toDouble();
    if (resolvedTicketRewardPercent <= 0) {
      return 0;
    }

    return (subtotal * (resolvedTicketRewardPercent / 100))
        .clamp(0.0, subtotal);
  }

  int _calculateAvailableSeats() {
    if (widget.event.eventType == EventType.sports &&
        widget.event.stadiumSections != null) {
      return widget.event.stadiumSections!
          .fold(0, (sum, section) => sum + section.availableSeats);
    }
    if (widget.event.eventType == EventType.cinema &&
        widget.event.cinemaSections != null) {
      return widget.event.cinemaSections!
          .fold(0, (sum, section) => sum + section.availableSeats);
    }
    return widget.event.availableTickets;
  }

  Widget _buildReviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reviews',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton(
            onPressed: _isLoadingReviewEligibility
                ? null
                : () {
                    if (_authService.isGuest) {
                      GuestActionGuard.showRestriction(
                        context,
                        navigateToLogin: true,
                      );
                      return;
                    }
                    if (!(_reviewEligibility?.eligible ?? false)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _reviewEligibility?.message ??
                                'Only verified attendees can review this event.',
                          ),
                          backgroundColor: AppColors.error,
                        ),
                      );
                      return;
                    }
                    _showReviewDialog();
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              disabledBackgroundColor: AppColors.orange10,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Write a Review',
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isLoadingReviewEligibility
              ? 'Checking review verification...'
              : (_reviewEligibility?.message ??
                  'Use the review code from Attended Events to post a review.'),
          style: TextStyle(
            color: (_reviewEligibility?.eligible ?? false)
                ? AppColors.textSecondary
                : AppColors.error,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoadingReviews)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: CircularProgressIndicator(
                valueColor:
                    AlwaysStoppedAnimation<Color>(AppColors.primaryOrange),
              ),
            ),
          )
        else if (_reviews.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'No reviews yet. Be the first to review!',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _reviews.length,
            itemBuilder: (context, index) {
              final review = _reviews[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.orange20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            review.isAnonymous
                                ? 'Anonymous'
                                : review.authorName,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(5, (i) {
                            return Icon(
                              Icons.star,
                              size: 14,
                              color: i < review.rating
                                  ? AppColors.primaryOrange
                                  : AppColors.textMuted,
                            );
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      review.text,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDate(review.createdAt),
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _loadReviews() async {
    try {
      final reviewsData = await ReviewServiceBackend.getReviewsByItem(
        type: 'event',
        itemId: widget.event.id,
      );

      if (mounted) {
        setState(() {
          _reviews = reviewsData.map((review) {
            if (review is Review) {
              return review;
            }
            final isAnonymous =
                review['is_anonymous'] == true || review['is_anonymous'] == 1;
            return Review(
              id: review['id']?.toString() ?? DateTime.now().toString(),
              authorName: isAnonymous
                  ? 'Anonymous'
                  : (review['username'] ??
                      review['author_name'] ??
                      review['authorName'] ??
                      'Anonymous'),
              rating: review['rating'] is num
                  ? (review['rating'] as num).toInt()
                  : int.tryParse(review['rating']?.toString() ?? '') ?? 5,
              text: review['comment'] ?? review['text'] ?? '',
              createdAt: review['created_at'] != null
                  ? DateTime.parse(review['created_at'])
                  : review['createdAt'] is DateTime
                      ? review['createdAt']
                      : DateTime.now(),
              isAnonymous: isAnonymous,
            );
          }).toList();
          _isLoadingReviews = false;
        });
      }
    } catch (e) {
      print('Error loading reviews: $e');
      if (mounted) {
        setState(() {
          _isLoadingReviews = false;
        });
      }
    }
  }

  Future<void> _loadReviewEligibility() async {
    if (_authService.isGuest) {
      setState(() {
        _isLoadingReviewEligibility = false;
        _reviewEligibility = const ReviewEligibility(
          eligible: false,
          requiresVerification: true,
          message:
              'Log in, then use the verification code from Attended Events to review this event.',
          verificationLocation: 'Attended Events',
        );
      });
      return;
    }

    try {
      final eligibility = await ReviewServiceBackend.getReviewEligibility(
        type: 'event',
        itemId: widget.event.id,
      );

      if (mounted) {
        setState(() {
          _reviewEligibility = eligibility;
          _isLoadingReviewEligibility = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingReviewEligibility = false;
          _reviewEligibility = const ReviewEligibility(
            eligible: false,
            requiresVerification: true,
            message:
                'We could not verify review access right now. Try again in a moment.',
            verificationLocation: 'Attended Events',
          );
        });
      }
    }
  }

  Widget _buildDetailSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.textPrimary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                content,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFestivalTicketCard({
    required String label,
    required String priceLabel,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primaryOrange : AppColors.textMuted,
            width: 2,
          ),
          color: isSelected
              ? AppColors.primaryOrange.withOpacity(0.1)
              : AppColors.orange10,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.primaryOrange
                    : AppColors.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              priceLabel,
              style: TextStyle(
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFestivalBooking() {
    final baseTicketPrice = _currentFestivalBaseTicketPrice();
    final baseTotalPrice = baseTicketPrice * _ticketsToBook;
    final discountAmount = _festivalDiscountAmount(_ticketsToBook);
    final totalPrice =
        (baseTotalPrice - discountAmount).clamp(0.0, baseTotalPrice);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_ticketRewardPercent > 0 || _hasSingleFreeTicketReward) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.primaryOrange.withOpacity(0.45)),
            ),
            child: Text(
              _hasSingleFreeTicketReward
                  ? _hasVipOnlyReward
                      ? '${widget.rewardLabel ?? 'VIP reward'} applied: 1 VIP ticket free'
                      : '${widget.rewardLabel ?? 'Ticket reward'} applied: 1 ticket free'
                  : '${widget.rewardLabel ?? 'Ticket reward'} applied: ${_ticketRewardPercent.toStringAsFixed(0)}% off this booking',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        // VIP Offer Information Section
        if (widget.event.vipOffer != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryOrange.withOpacity(0.15),
                  AppColors.primaryOrange.withOpacity(0.1)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.primaryOrange.withOpacity(0.5), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.stars, color: AppColors.primaryOrange, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.event.vipOffer!.title,
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.event.vipOffer!.description,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'VIP Perks Include:',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ...widget.event.vipOffer!.perks.map((perk) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: AppColors.primaryOrange,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            perk,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],

        Text(
          'Select Ticket Type',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (!_hasVipOnlyReward)
              SizedBox(
                width: 150,
                child: _buildFestivalTicketCard(
                  label: 'Regular',
                  priceLabel: _formatTicketPriceLabel(widget.event.price),
                  isSelected: _selectedFestivalTicketType == 'standard',
                  onTap: () {
                    setState(() {
                      _selectedFestivalTicketType = 'standard';
                    });
                  },
                ),
              ),
            if (!_hasVipOnlyReward && _hasStudentFestivalOption)
              SizedBox(
                width: 150,
                child: _buildFestivalTicketCard(
                  label: 'Student',
                  priceLabel:
                      _formatTicketPriceLabel(widget.event.studentPrice ?? 0),
                  isSelected: _selectedFestivalTicketType == 'student',
                  onTap: () {
                    setState(() {
                      _selectedFestivalTicketType = 'student';
                    });
                  },
                ),
              ),
            if (_hasVipFestivalOption)
              SizedBox(
                width: 150,
                child: _buildFestivalTicketCard(
                  label: 'VIP',
                  priceLabel: _formatTicketPriceLabel(
                    widget.event.vipPrice ?? (widget.event.price * 2),
                  ),
                  isSelected: _selectedFestivalTicketType == 'vip',
                  onTap: () {
                    setState(() {
                      _selectedFestivalTicketType = 'vip';
                    });
                  },
                ),
              ),
          ],
        ),
        if (_isStudentFestivalTicket && widget.event.requiresStudentId) ...[
          const SizedBox(height: 20),
          TextField(
            controller: _studentIdController,
            decoration: InputDecoration(
              labelText: 'Student ID',
              hintText: 'Enter your student ID to unlock the student ticket',
              filled: true,
              fillColor: AppColors.orange10,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),

        Text(
          'Number of Tickets',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                if (_ticketsToBook > 1) {
                  setState(() => _ticketsToBook--);
                }
              },
              icon: const Icon(Icons.remove, color: AppColors.textPrimary),
            ),
            Text(
              '$_ticketsToBook',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: () {
                if (_ticketsToBook < 10) {
                  setState(() => _ticketsToBook++);
                }
              },
              icon: const Icon(Icons.add, color: AppColors.primaryOrange),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryOrange,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total:',
                style: TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatTicketPriceLabel(totalPrice),
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              if (_ticketRewardPercent > 0 || _hasSingleFreeTicketReward) ...[
                const SizedBox(height: 6),
                Text(
                  'Original: ${_formatTicketPriceLabel(baseTotalPrice)}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
              if (_hasSingleFreeTicketReward && _ticketsToBook > 1) ...[
                const SizedBox(height: 4),
                Text(
                  _hasVipOnlyReward
                      ? 'Only 1 VIP ticket is free. The other ${_ticketsToBook - 1} ticket${_ticketsToBook - 1 == 1 ? '' : 's'} stay paid.'
                      : 'Only 1 ticket is free. The other ${_ticketsToBook - 1} ticket${_ticketsToBook - 1 == 1 ? '' : 's'} stay paid.',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _authService.isGuest
                      ? () => GuestActionGuard.showRestriction(
                            context,
                            navigateToLogin: true,
                          )
                      : _showFestivalCheckoutSheet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Checkout',
                    style: TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCinemaSeatSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Your Seats',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.textPrimary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primaryOrange.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline,
                  color: AppColors.primaryOrange, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tap to open seat selection with full cinema layout',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_selectedSeats.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.primaryOrange.withOpacity(0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected (${_selectedSeats.length})',
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ..._selectedSeats.map((seat) => Text(
                      '${seat.sectionName} - ${seat.seatNumber}',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    )),
              ],
            ),
          ),
        const SizedBox(height: 16),

        // Open cinema seat selection screen button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () async {
              final result = await Navigator.push<List<SeatSelection>>(
                context,
                MaterialPageRoute(
                  builder: (context) => CinemaSeatSelectionScreen(
                    event: widget.event,
                    bookingDiscountPercent: _ticketRewardPercent,
                    singleFreeTicketReward: _hasSingleFreeTicketReward,
                    vipOnlyReward: _hasVipOnlyReward,
                    rewardLabel: widget.rewardLabel,
                    onRewardConsumed: widget.onRewardConsumed,
                    onSeatsSelected: (seats) {
                      setState(() {
                        _selectedSeats.clear();
                        _selectedSeats.addAll(seats);
                      });
                    },
                  ),
                ),
              );
              if (result != null) {
                setState(() {
                  _selectedSeats.clear();
                  _selectedSeats.addAll(result);
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Open Seat Selection',
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStadiumSeatSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Your Seats',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.textPrimary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primaryOrange.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.stadium, color: AppColors.primaryOrange, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tap to open stadium view, zoom into a section and pick seats',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_selectedSeats.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.primaryOrange.withOpacity(0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected (${_selectedSeats.length})',
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ..._selectedSeats.map((seat) => Text(
                      '${seat.sectionName} - ${seat.seatNumber ?? 'General'}',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    )),
              ],
            ),
          ),
        const SizedBox(height: 16),

        // Open stadium seat selection screen button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () async {
              final result = await Navigator.push<List<SeatSelection>>(
                context,
                MaterialPageRoute(
                  builder: (context) => StadiumSeatSelectionScreen(
                    event: widget.event,
                    bookingDiscountPercent: _ticketRewardPercent,
                    singleFreeTicketReward: _hasSingleFreeTicketReward,
                    vipOnlyReward: _hasVipOnlyReward,
                    rewardLabel: widget.rewardLabel,
                    onRewardConsumed: widget.onRewardConsumed,
                    onSeatsSelected: (seats) {
                      setState(() {
                        _selectedSeats.clear();
                        _selectedSeats.addAll(seats);
                      });
                    },
                  ),
                ),
              );
              if (result != null) {
                setState(() {
                  _selectedSeats.clear();
                  _selectedSeats.addAll(result);
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Open Seat Selection',
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.orange10,
            flexibleSpace: FlexibleSpaceBar(
              background: widget.event.imageUrl != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(
                          imageUrl: widget.event.imageUrl,
                          fit: BoxFit.cover,
                          fallback: Container(color: AppColors.orange20),
                        ),
                        // subtle gradient overlay for readability
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.primaryOrange.withOpacity(0.2),
                                Colors.transparent
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryOrange,
                            AppColors.primaryOrange
                          ],
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.event,
                          size: 120,
                          color: AppColors.orange20,
                        ),
                      ),
                    ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: AppColors.primaryOrange.withOpacity(0.5)),
                    ),
                    child: Text(
                      widget.event.category,
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(
                    widget.event.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Rating and availability
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star,
                              size: 20, color: AppColors.textPrimary),
                          const SizedBox(width: 8),
                          Text(
                            '${widget.event.rating} (${widget.event.totalTickets} total)',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: widget.event.hasAvailableTickets
                              ? AppColors.primaryOrange.withOpacity(0.2)
                              : AppColors.errorLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: widget.event.hasAvailableTickets
                                ? AppColors.primaryOrange.withOpacity(0.5)
                                : AppColors.error,
                          ),
                        ),
                        child: Text(
                          '${_calculateAvailableSeats()} available',
                          style: TextStyle(
                            color: widget.event.hasAvailableTickets
                                ? AppColors.primaryOrange
                                : AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Event details
                  _buildDetailSection(
                    icon: Icons.calendar_today,
                    title: 'Date & Time',
                    content: _formatDateTime(widget.event.dateTime),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailSection(
                    icon: Icons.location_on,
                    title: 'Location',
                    content: widget.event.location,
                  ),
                  const SizedBox(height: 16),
                  _buildDetailSection(
                    icon: Icons.description,
                    title: 'About',
                    content: widget.event.description,
                  ),
                  const SizedBox(height: 32),

                  // Review section
                  _buildReviewSection(),
                  const SizedBox(height: 32),

                  // Booking section - seat/ticket selection only (without Book button)
                  if (widget.event.hasAvailableTickets) ...[
                    if (widget.event.eventType == EventType.festival)
                      _buildFestivalBooking()
                    else if (widget.event.eventType == EventType.sports)
                      _buildStadiumSeatSelection()
                    else if (widget.event.eventType == EventType.cinema)
                      _buildCinemaSeatSelection(),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }

  void _showReviewDialog() {
    if (_authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => _ReviewDialogWidget(
        eventId: widget.event.id,
        verificationLocation:
            _reviewEligibility?.verificationLocation ?? 'Attended Events',
        onReviewPosted: _loadReviews,
      ),
    );
  }

  Future<void> _showFestivalCheckoutSheet() async {
    final rewardsFuture = _authService.getUserRewards();
    Reward? selectedReward;
    String paymentMethod = 'card';
    bool isSubmitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final lockedReward = _hasLockedTicketReward;
            final appliedPercent = lockedReward
                ? _ticketRewardPercent
                : (selectedReward == null
                    ? 0.0
                    : ticketDiscountPercent(selectedReward!));
            final hasFreeTicketReward = lockedReward
                ? _hasSingleFreeTicketReward
                : selectedReward != null &&
                    isSingleFreeTicketReward(selectedReward!);
            final appliedLabel = lockedReward
                ? (widget.rewardLabel ?? 'Ticket reward')
                : selectedReward?.name;
            final basePrice = _currentFestivalBaseTicketPrice();
            final subtotal = basePrice * _ticketsToBook;
            final totalPrice = (subtotal -
                    _festivalDiscountAmount(
                      _ticketsToBook,
                      ticketRewardPercent: appliedPercent,
                      singleFreeTicketReward: hasFreeTicketReward,
                    ))
                .clamp(0.0, subtotal);

            Future<void> completeCheckout() async {
              if (!sheetContext.mounted) return;
              setModalState(() {
                isSubmitting = true;
              });

              Navigator.pop(sheetContext);
              await _confirmFestivalBooking(
                ticketRewardPercent: appliedPercent,
                singleFreeTicketReward: hasFreeTicketReward,
                paymentMethod: paymentMethod,
                rewardLabel: appliedLabel,
                onRewardConsumed: lockedReward
                    ? widget.onRewardConsumed
                    : selectedReward == null
                        ? null
                        : () => consumeTicketReward(selectedReward!),
              );
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  20 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ticket Checkout',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          IconButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.orange10,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.orange20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.event.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$_ticketsToBook ticket${_ticketsToBook == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Subtotal: ${_formatTicketPriceLabel(subtotal)}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if ((appliedLabel ?? '').trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                '$appliedLabel applied',
                                style: const TextStyle(
                                  color: AppColors.primaryOrange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (totalPrice < subtotal) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Total: ${_formatTicketPriceLabel(totalPrice)}',
                                style: const TextStyle(
                                  color: AppColors.primaryOrange,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Ticket Rewards',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (lockedReward)
                        TicketCheckoutNotice(
                          icon: Icons.card_giftcard,
                          color: AppColors.primaryOrange,
                          message:
                              '${widget.rewardLabel ?? 'Ticket reward'} is already applied to this booking.',
                        )
                      else
                        FutureBuilder<List<Reward>>(
                          future: rewardsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return const TicketCheckoutNotice(
                                icon: Icons.error_outline,
                                color: AppColors.error,
                                message: 'Failed to load your ticket rewards.',
                              );
                            }

                            final ticketRewards = (snapshot.data ?? const [])
                                .where((reward) => canUseTicketReward(
                                      reward: reward,
                                      event: widget.event,
                                      vipSelection: _isVipFestivalTicket,
                                    ))
                                .toList();

                            return Column(
                              children: [
                                TicketCheckoutOptionTile(
                                  title: 'No reward',
                                  subtitle: 'Book at the normal ticket price',
                                  icon: Icons.remove_circle_outline,
                                  groupValue: selectedReward?.id ?? 'none',
                                  value: 'none',
                                  onChanged: isSubmitting
                                      ? null
                                      : (_) {
                                          setModalState(() {
                                            selectedReward = null;
                                          });
                                        },
                                ),
                                if (ticketRewards.isEmpty)
                                  const TicketCheckoutNotice(
                                    icon: Icons.info_outline,
                                    color: AppColors.textMuted,
                                    message:
                                        'No ticket rewards in your inventory match this booking.',
                                  )
                                else
                                  ...ticketRewards.map(
                                    (reward) => TicketRewardSelectionTile(
                                      reward: reward,
                                      selected: selectedReward?.id == reward.id,
                                      groupValue: selectedReward?.id ?? 'none',
                                      subtitle: reward.description.isEmpty
                                          ? isSingleFreeTicketReward(reward)
                                              ? 'Makes 1 ticket free'
                                              : '${ticketDiscountPercent(reward).toStringAsFixed(0)}% off this booking'
                                          : reward.description,
                                      onTap: isSubmitting
                                          ? null
                                          : () {
                                              setModalState(() {
                                                selectedReward = reward;
                                              });
                                            },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: 16),
                      TicketPaymentSection(
                        paymentMethod: paymentMethod,
                        enabled: !isSubmitting,
                        onChanged: (value) {
                          setModalState(() {
                            paymentMethod = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.orange10,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.orange20),
                        ),
                        child: Column(
                          children: [
                            TicketSummaryRow(
                              label: 'Subtotal',
                              value: _formatTicketPriceLabel(subtotal),
                            ),
                            if (totalPrice < subtotal) ...[
                              const SizedBox(height: 8),
                              TicketSummaryRow(
                                label: 'Discount',
                                value:
                                    '-${_formatTicketPriceLabel(subtotal - totalPrice)}',
                                valueColor: AppColors.primaryOrange,
                              ),
                            ],
                            const SizedBox(height: 10),
                            Divider(color: AppColors.orange20, height: 1),
                            const SizedBox(height: 10),
                            TicketSummaryRow(
                              label: 'Total',
                              value: _formatTicketPriceLabel(totalPrice),
                              isStrong: true,
                              valueColor: AppColors.primaryOrange,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isSubmitting ? null : completeCheckout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Pay and Confirm Booking',
                            style: TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmFestivalBooking({
    double? ticketRewardPercent,
    bool? singleFreeTicketReward,
    required String paymentMethod,
    String? rewardLabel,
    Future<void> Function()? onRewardConsumed,
  }) async {
    if (!widget.event.hasAvailableTickets) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tickets available'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_ticketsToBook > widget.event.availableTickets) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Only ${widget.event.availableTickets} tickets left'),
          backgroundColor: AppColors.primaryOrange,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_authService.currentUser == null || _authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    if (_isStudentFestivalTicket &&
        widget.event.requiresStudentId &&
        _studentIdController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your student ID to claim the student ticket'),
          backgroundColor: AppColors.primaryOrange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }

    final basePrice = _currentFestivalBaseTicketPrice();
    final subtotal = basePrice * _ticketsToBook;
    final totalPrice = (subtotal -
            _festivalDiscountAmount(
              _ticketsToBook,
              ticketRewardPercent: ticketRewardPercent,
              singleFreeTicketReward: singleFreeTicketReward,
            ))
        .clamp(0.0, subtotal);

    try {
      final booking = await _authService.bookTickets(
        eventId: widget.event.id,
        eventTitle: widget.event.title,
        ticketCount: _ticketsToBook,
        totalPrice: totalPrice.toDouble(),
        isVIPTicket: _isVipFestivalTicket,
      );

      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (booking != null && mounted) {
        if (onRewardConsumed != null) {
          await onRewardConsumed.call();
        }
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => TicketPaymentSuccessDialog(
            title: widget.event.title,
            amount: _formatTicketPriceLabel(totalPrice),
            paymentMethod: paymentMethod,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking failed. Please try again.'),
            duration: Duration(seconds: 2),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

class _ReviewDialogWidget extends StatefulWidget {
  final String eventId;
  final String verificationLocation;
  final VoidCallback onReviewPosted;

  const _ReviewDialogWidget({
    required this.eventId,
    required this.verificationLocation,
    required this.onReviewPosted,
  });

  @override
  State<_ReviewDialogWidget> createState() => _ReviewDialogWidgetState();
}

class _ReviewDialogWidgetState extends State<_ReviewDialogWidget> {
  int _rating = 5;
  bool _isAnonymous = false;
  late TextEditingController _reviewController;
  late TextEditingController _verificationController;

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController();
    _verificationController = TextEditingController();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _verificationController.dispose();
    super.dispose();
  }

  Future<void> _pasteVerificationCode() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard is empty'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _verificationController.text = text;
      _verificationController.selection = TextSelection.collapsed(
        offset: _verificationController.text.length,
      );
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Review code pasted'),
        backgroundColor: AppColors.primaryOrange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: const Text(
        'Write a Review',
        style: TextStyle(color: AppColors.textPrimary),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rating',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _rating = index + 1;
                    });
                  },
                  child: Icon(
                    Icons.star,
                    size: 32,
                    color: index < _rating
                        ? AppColors.primaryOrange
                        : AppColors.textMuted,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your Review',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Share your thoughts...',
                hintStyle: TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Verification Code',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the code from ${widget.verificationLocation}.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _pasteVerificationCode,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('Paste'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                ),
              ),
            ),
            TextField(
              controller: _verificationController,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'EVT-0001-AB12CD34',
                hintStyle: TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.orange20),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _isAnonymous,
                  onChanged: (value) {
                    setState(() {
                      _isAnonymous = value ?? false;
                      print(
                          'DEBUG: Checkbox tapped, _isAnonymous now: $_isAnonymous');
                    });
                  },
                  fillColor: MaterialStateProperty.all(AppColors.primaryOrange),
                  checkColor: AppColors.white,
                ),
                const Text(
                  'Post as Anonymous',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_reviewController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please write a review'),
                  backgroundColor: AppColors.primaryOrange,
                ),
              );
              return;
            }

            if (_verificationController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter your verification code'),
                  backgroundColor: AppColors.primaryOrange,
                ),
              );
              return;
            }

            try {
              print(
                  'DEBUG: _isAnonymous value before creating review: $_isAnonymous');
              print('DEBUG: _rating value: $_rating');
              print('DEBUG: comment: ${_reviewController.text}');

              final success = await ReviewServiceBackend.createReview(
                eventId: widget.eventId,
                rating: _rating,
                comment: _reviewController.text,
                isAnonymous: _isAnonymous,
                verificationCode: _verificationController.text,
              );

              if (success && mounted) {
                Navigator.pop(context);
                widget.onReviewPosted();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review posted successfully!'),
                    backgroundColor: AppColors.primaryOrange,
                  ),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to post review'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                print('Review creation error: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Error: ${e.toString().replaceAll('Exception:', '').trim()}'),
                    backgroundColor: AppColors.error,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
          ),
          child: const Text(
            'Post Review',
            style: TextStyle(color: AppColors.white),
          ),
        ),
      ],
    );
  }
}
