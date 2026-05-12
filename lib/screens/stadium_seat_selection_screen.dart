import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/event.dart';
import '../models/booking.dart';
import '../models/reward.dart';
import '../services/auth_service_backend.dart';
import '../services/seat_reservation_storage.dart';
import '../theme/app_colors.dart';
import '../utils/currency_formatter.dart';
import '../utils/guest_action_guard.dart';
import '../utils/ticket_reward_utils.dart';
import '../widgets/ticket_checkout_notice.dart';
import '../widgets/ticket_checkout_widgets.dart';

/// Compute section positions to match a stadium seating map layout similar
/// to the attached image. Returns a map of sectionId -> Offset.
Map<String, Offset> computeSectionPositions(
    List<StadiumSection> sections, Size size) {
  final positions = <String, Offset>{};
  final width = size.width;
  final height = size.height;

  final topRowY = height * 0.10;
  final secondRowY = height * 0.18;
  final leftOuterStartY = height * 0.20;
  final leftOuterEndY = height * 0.64;
  final leftInnerStartY = height * 0.26;
  final leftInnerEndY = height * 0.58;
  final rightOuterStartY = height * 0.23;
  final rightOuterEndY = height * 0.62;
  final rightInnerStartY = height * 0.30;
  final rightInnerEndY = height * 0.56;
  final upperBottomRowY = height * 0.72;
  final lowerBottomRowY = height * 0.80;

  final topIds = ['E101', 'E102', 'E103', 'E104'];
  final secondIds = ['E201', 'E202', 'E203', 'E204'];
  final leftOuterIds = ['N101', 'N102', 'N103', 'N104'];
  final leftInnerIds = ['N201', 'N202', 'N203', 'N204'];
  final rightOuterIds = ['S101', 'S102', 'S103', 'S104'];
  final rightInnerIds = ['S201', 'S202', 'S203', 'S204'];
  final upperBottomIds = ['W201', 'W202', 'W203', 'W204'];
  final lowerBottomIds = ['W101', 'W102', 'W103', 'W104'];

  // Helper to place ids horizontally centered between margins
  void placeRow(
      List<String> ids, double y, double leftMargin, double rightMargin) {
    if (ids.isEmpty) return;
    final span = rightMargin - leftMargin;
    for (int i = 0; i < ids.length; i++) {
      final t = ids.length == 1 ? 0.5 : i / (ids.length - 1);
      final x = leftMargin + span * t;
      positions[ids[i]] = Offset(x, y);
    }
  }

  placeRow(topIds, topRowY, width * 0.08, width * 0.92);
  placeRow(secondIds, secondRowY, width * 0.10, width * 0.90);

  for (int i = 0; i < leftOuterIds.length; i++) {
    final t = leftOuterIds.length == 1 ? 0.5 : i / (leftOuterIds.length - 1);
    final y = leftOuterStartY + (leftOuterEndY - leftOuterStartY) * t;
    positions[leftOuterIds[i]] = Offset(width * 0.05, y);
  }

  for (int i = 0; i < leftInnerIds.length; i++) {
    final t = leftInnerIds.length == 1 ? 0.5 : i / (leftInnerIds.length - 1);
    final y = leftInnerStartY + (leftInnerEndY - leftInnerStartY) * t;
    positions[leftInnerIds[i]] = Offset(width * 0.15, y);
  }

  for (int i = 0; i < rightOuterIds.length; i++) {
    final t = rightOuterIds.length == 1 ? 0.5 : i / (rightOuterIds.length - 1);
    final y = rightOuterStartY + (rightOuterEndY - rightOuterStartY) * t;
    positions[rightOuterIds[i]] = Offset(width * 0.95, y);
  }

  for (int i = 0; i < rightInnerIds.length; i++) {
    final t = rightInnerIds.length == 1 ? 0.5 : i / (rightInnerIds.length - 1);
    final y = rightInnerStartY + (rightInnerEndY - rightInnerStartY) * t;
    positions[rightInnerIds[i]] = Offset(width * 0.85, y);
  }

  placeRow(upperBottomIds, upperBottomRowY, width * 0.18, width * 0.82);
  placeRow(lowerBottomIds, lowerBottomRowY, width * 0.12, width * 0.88);

  // For any provided sections that weren't in the above lists, distribute them
  // around the oval fallback positions.
  final unused = sections.where((s) => !positions.containsKey(s.id)).toList();
  if (unused.isNotEmpty) {
    final center = Offset(width / 2, height / 2);
    final r = math.min(width, height) * 0.36;
    for (int i = 0; i < unused.length; i++) {
      final angle = (2 * math.pi) * (i / unused.length);
      positions[unused[i].id] = Offset(
          center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
    }
  }

  return positions;
}

/// StadiumSeatSelectionScreen - Interactive stadium map with zoom capability
/// Shows bird's eye view of stadium, click section to zoom in and select seats
class StadiumSeatSelectionScreen extends StatefulWidget {
  final Event event;
  final Function(List<SeatSelection>) onSeatsSelected;
  final double bookingDiscountPercent;
  final bool singleFreeTicketReward;
  final bool vipOnlyReward;
  final String? rewardLabel;
  final Future<void> Function()? onRewardConsumed;

  const StadiumSeatSelectionScreen({
    super.key,
    required this.event,
    required this.onSeatsSelected,
    this.bookingDiscountPercent = 0,
    this.singleFreeTicketReward = false,
    this.vipOnlyReward = false,
    this.rewardLabel,
    this.onRewardConsumed,
  });

  @override
  State<StadiumSeatSelectionScreen> createState() =>
      _StadiumSeatSelectionScreenState();
}

class _StadiumSeatSelectionScreenState extends State<StadiumSeatSelectionScreen>
    with SingleTickerProviderStateMixin {
  final List<SeatSelection> _selectedSeats = [];
  final _authService = AuthServiceBackend();
  StadiumSection? _selectedSection;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _loadReservedSeats();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Handle section tap - zoom into section
  void _handleSectionTap(StadiumSection section) {
    if (widget.vipOnlyReward && !section.isVIP) {
      _showVipSeatRequiredMessage();
      return;
    }

    setState(() {
      _selectedSection = section;
      _animationController.forward(from: 0.0);
    });
  }

  /// Go back to stadium overview
  void _handleBackToOverview() {
    _animationController.reverse().then((_) {
      setState(() {
        _selectedSection = null;
      });
    });
  }

  /// Handle seat tap
  void _handleSeatTap(StadiumSection section, int seatIndex) {
    if (widget.vipOnlyReward && !section.isVIP) {
      _showVipSeatRequiredMessage();
      return;
    }

    setState(() {
      final seatNumber = 'Seat ${seatIndex + 1}';
      final existingIndex = _selectedSeats.indexWhere(
          (s) => s.sectionId == section.id && s.seatNumber == seatNumber);

      if (existingIndex >= 0) {
        // Deselect
        _selectedSeats.removeAt(existingIndex);
      } else if (_selectedSeats.length < 10) {
        // Select
        _selectedSeats.add(SeatSelection(
          sectionId: section.id,
          sectionName: section.name,
          seatNumber: seatNumber,
          price: section.price,
          isVIP: section.isVIP,
        ));
      }
    });
  }

  /// Check if seat is selected
  bool _isSeatSelected(StadiumSection section, int seatIndex) {
    final seatNumber = 'Seat ${seatIndex + 1}';
    return _selectedSeats
        .any((s) => s.sectionId == section.id && s.seatNumber == seatNumber);
  }

  /// Check if seat is available based on the section's availability map
  bool _isSeatAvailable(StadiumSection section, int seatIndex) {
    if (seatIndex < 0 || seatIndex >= section.totalSeats) {
      return false;
    }
    return section.seatAvailability[seatIndex];
  }

  /// Extract numeric part from a seat label like "Seat 12"
  int? _parseSeatNumber(String? seatLabel) {
    if (seatLabel == null || seatLabel.isEmpty) return null;
    final match = RegExp(r'(\d+)').firstMatch(seatLabel);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  StadiumSection? _findStadiumSection(
      String sectionId, List<StadiumSection> sections) {
    for (final section in sections) {
      if (section.id == sectionId) return section;
    }
    return null;
  }

  Future<void> _loadReservedSeats() async {
    final eventId = widget.event.id;
    final sections = widget.event.stadiumSections;
    if (sections == null) return;

    final stored =
        await SeatReservationStorage().loadSectionReservations(eventId);
    if (!mounted || stored.isEmpty) return;

    setState(() {
      for (final entry in stored.entries) {
        final section = _findStadiumSection(entry.key, sections);
        if (section == null) continue;
        for (final seatIndex in entry.value) {
          if (seatIndex < 0 || seatIndex >= section.totalSeats) continue;
          section.seatAvailability[seatIndex] = false;
        }
      }
    });
  }

  Future<void> _markSelectedSeatsAsTaken() async {
    final sections = widget.event.stadiumSections;
    if (sections == null || _selectedSeats.isEmpty) return;

    final storage = SeatReservationStorage();
    final eventId = widget.event.id;
    final Map<String, List<int>> additions = {};

    for (final seat in _selectedSeats) {
      final seatNumber = _parseSeatNumber(seat.seatNumber);
      if (seatNumber == null) continue;
      final seatIndex = seatNumber - 1;
      if (seatIndex < 0) continue;

      final section = _findStadiumSection(seat.sectionId, sections);
      if (section == null || seatIndex >= section.totalSeats) continue;
      section.seatAvailability[seatIndex] = false;
      additions.putIfAbsent(section.id, () => []).add(seatIndex);
    }

    if (additions.isEmpty) return;
    await Future.wait(
      additions.entries.map(
        (entry) => storage.addSectionSeats(eventId, entry.key, entry.value),
      ),
    );
  }

  bool get _hasLockedTicketReward =>
      widget.bookingDiscountPercent > 0 || widget.singleFreeTicketReward;

  bool get _hasVipSeatSelection => _selectedSeats.any((seat) => seat.isVIP);

  /// Get total price
  double get _totalPrice => _calculateTotalPrice();

  double _calculateTotalPrice({
    double? bookingDiscountPercent,
    bool? singleFreeTicketReward,
    bool? vipOnlyReward,
  }) {
    final subtotal =
        _selectedSeats.fold<double>(0, (sum, seat) => sum + seat.price);
    final hasSingleFreeTicketReward =
        singleFreeTicketReward ?? widget.singleFreeTicketReward;
    final requiresVipSeat = vipOnlyReward ?? widget.vipOnlyReward;

    if (hasSingleFreeTicketReward && _selectedSeats.isNotEmpty) {
      return (subtotal -
              _calculateRewardFreeSeatPrice(vipOnlyReward: requiresVipSeat))
          .clamp(0.0, subtotal);
    }
    final discountPercent =
        (bookingDiscountPercent ?? widget.bookingDiscountPercent)
            .clamp(0, 100)
            .toDouble();
    return (subtotal * (1 - (discountPercent / 100))).clamp(0.0, subtotal);
  }

  double get _subtotalPrice =>
      _selectedSeats.fold<double>(0, (sum, seat) => sum + seat.price);

  double _calculateRewardFreeSeatPrice({required bool vipOnlyReward}) {
    final eligibleSeats = vipOnlyReward
        ? _selectedSeats.where((seat) => seat.isVIP).toList()
        : _selectedSeats;
    if (eligibleSeats.isEmpty) {
      return 0;
    }
    return eligibleSeats
        .map((seat) => seat.price)
        .reduce((a, b) => a > b ? a : b);
  }

  void _showSeatRequiredMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Select at least one seat'),
        backgroundColor: AppColors.primaryOrange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showVipSeatRequiredMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Select a VIP seat to use this reward'),
        backgroundColor: AppColors.primaryOrange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showCheckoutSheet() async {
    if (_selectedSeats.isEmpty) {
      _showSeatRequiredMessage();
      return;
    }

    if (widget.vipOnlyReward && !_selectedSeats.any((seat) => seat.isVIP)) {
      _showVipSeatRequiredMessage();
      return;
    }

    if (_authService.currentUser == null || _authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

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
                ? widget.bookingDiscountPercent
                : (selectedReward == null
                    ? 0.0
                    : ticketDiscountPercent(selectedReward!));
            final hasFreeSeatReward = lockedReward
                ? widget.singleFreeTicketReward
                : selectedReward != null &&
                    isSingleFreeTicketReward(selectedReward!);
            final vipOnlyReward = lockedReward
                ? widget.vipOnlyReward
                : selectedReward != null && isVipTicketReward(selectedReward!);
            final appliedLabel = lockedReward
                ? (widget.rewardLabel ?? 'Ticket reward')
                : selectedReward?.name;
            final totalPrice = _calculateTotalPrice(
              bookingDiscountPercent: appliedPercent,
              singleFreeTicketReward: hasFreeSeatReward,
              vipOnlyReward: vipOnlyReward,
            );

            Future<void> completeCheckout() async {
              if (!sheetContext.mounted) return;
              setModalState(() {
                isSubmitting = true;
              });

              Navigator.pop(sheetContext);
              await _completeBooking(
                totalPrice: totalPrice,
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
                              '${_selectedSeats.length} seat${_selectedSeats.length == 1 ? '' : 's'} selected',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Subtotal: ${CurrencyFormatter.formatEur2Decimals(_subtotalPrice)}',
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
                            if (totalPrice < _subtotalPrice) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Total: ${CurrencyFormatter.formatEur2Decimals(totalPrice)}',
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
                                      vipSelection: _hasVipSeatSelection,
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
                                        'No ticket rewards in your inventory match these selected seats.',
                                  )
                                else
                                  ...ticketRewards.map(
                                    (reward) => TicketRewardSelectionTile(
                                      reward: reward,
                                      selected: selectedReward?.id == reward.id,
                                      groupValue: selectedReward?.id ?? 'none',
                                      subtitle: reward.description.isEmpty
                                          ? isSingleFreeTicketReward(reward)
                                              ? 'Makes 1 selected seat free'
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
                              value: CurrencyFormatter.formatEur2Decimals(
                                _subtotalPrice,
                              ),
                            ),
                            if (totalPrice < _subtotalPrice) ...[
                              const SizedBox(height: 8),
                              TicketSummaryRow(
                                label: 'Discount',
                                value:
                                    '-${CurrencyFormatter.formatEur2Decimals(_subtotalPrice - totalPrice)}',
                                valueColor: AppColors.primaryOrange,
                              ),
                            ],
                            const SizedBox(height: 10),
                            Divider(color: AppColors.orange20, height: 1),
                            const SizedBox(height: 10),
                            TicketSummaryRow(
                              label: 'Total',
                              value: CurrencyFormatter.formatEur2Decimals(
                                totalPrice,
                              ),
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

  Future<void> _completeBooking({
    required double totalPrice,
    required String paymentMethod,
    String? rewardLabel,
    Future<void> Function()? onRewardConsumed,
  }) async {
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      final booking = await _authService.bookTickets(
        eventId: widget.event.id,
        eventTitle: widget.event.title,
        ticketCount: _selectedSeats.length,
        totalPrice: totalPrice,
        selectedSeats: List<SeatSelection>.from(_selectedSeats),
      );

      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (booking != null && mounted) {
        if (onRewardConsumed != null) {
          await onRewardConsumed.call();
        }
        if (!mounted) return;
        await _markSelectedSeatsAsTaken();
        if (!mounted) return;
        widget.onSeatsSelected(_selectedSeats);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => TicketPaymentSuccessDialog(
            title: widget.event.title,
            amount: CurrencyFormatter.formatEur2Decimals(totalPrice),
            paymentMethod: paymentMethod,
          ),
        );
        if (!mounted) return;
        Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final sections = widget.event.stadiumSections ?? [];

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          _selectedSection == null ? 'Stadium Seating' : _selectedSection!.name,
          style: const TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        centerTitle: true,
        leading: _selectedSection != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _handleBackToOverview,
              )
            : null,
      ),
      body: Stack(
        children: [
          // Stadium Overview
          if (_selectedSection == null)
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.bookingDiscountPercent > 0 ||
                      widget.singleFreeTicketReward) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primaryOrange.withOpacity(0.45),
                        ),
                      ),
                      child: Text(
                        widget.singleFreeTicketReward
                            ? widget.vipOnlyReward
                                ? '${widget.rewardLabel ?? 'VIP reward'} applied: 1 selected VIP seat free'
                                : '${widget.rewardLabel ?? 'Ticket reward'} applied: 1 selected seat free'
                            : '${widget.rewardLabel ?? 'Ticket reward'} applied: ${widget.bookingDiscountPercent.toStringAsFixed(0)}% off all selected seats',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.vipOnlyReward) ...[
                    const Text(
                      'Only VIP sections can use this reward.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.orange10,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '⚽ STADIUM MAP',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildStadiumMap(sections),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildLegend(),
                  const SizedBox(height: 20),
                  const Text(
                    'Available Sections:',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._buildSectionsByStand(sections),
                  const SizedBox(height: 20),
                ],
              ),
            )
          // Section Detail View
          else
            _buildSectionDetailView(_selectedSection!, sections),
        ],
      ),
    );
  }

  /// Build interactive stadium map with oval layout
  Widget _buildStadiumMap(List<StadiumSection> sections) {
    if (sections.isEmpty) {
      return const SizedBox(
        height: 240,
        child: Center(
          child: Text(
            'No stadium sections available',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          width: 520,
          height: 360,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ColoredBox(
                  color: AppColors.white,
                  child: Image.asset(
                    'assets/images/venue_1324.jpg',
                    width: width,
                    height: height,
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Build legend
  Widget _buildLegend() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildLegendItem('Available', AppColors.orange20),
          const SizedBox(width: 16),
          _buildLegendItem('Selected', AppColors.primaryOrange),
          const SizedBox(width: 16),
          _buildLegendItem('Taken', AppColors.textMuted),
        ],
      ),
    );
  }

  /// Build legend item
  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  /// Build section info card
  // ignore: unused_element
  Widget _buildSectionInfo(
      StadiumSection section, List<StadiumSection> sections) {
    return GestureDetector(
      onTap: () => _handleSectionTap(section),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        color: AppColors.orange10,
        child: ListTile(
          title: Text(
            section.name,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            '${section.availableSeats}/${section.totalSeats} available • ${CurrencyFormatter.formatEurPerUnit(section.price)}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          trailing: Icon(
            Icons.chevron_right,
            color: AppColors.primaryOrange,
          ),
        ),
      ),
    );
  }

  /// Build sections grouped by stand
  List<Widget> _buildSectionsByStand(List<StadiumSection> sections) {
    final standGroups = <String, List<StadiumSection>>{};

    for (final section in sections) {
      final standCode = section.id.isNotEmpty ? section.id[0] : '?';
      standGroups.putIfAbsent(standCode, () => []).add(section);
    }

    const standOrder = ['N', 'E', 'S', 'W'];
    final orderedStandCodes = standGroups.keys.toList()
      ..sort((a, b) {
        final aIndex = standOrder.indexOf(a);
        final bIndex = standOrder.indexOf(b);
        if (aIndex == -1 && bIndex == -1) return a.compareTo(b);
        if (aIndex == -1) return 1;
        if (bIndex == -1) return -1;
        return aIndex.compareTo(bIndex);
      });

    return orderedStandCodes.expand((standCode) {
      final standSections = standGroups[standCode]!..sort(_compareSections);
      final firstFloor =
          standSections.where((section) => _floorNumber(section) == 1).toList();
      final secondFloor =
          standSections.where((section) => _floorNumber(section) == 2).toList();

      return [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Text(
            _standTitle(standCode),
            style: const TextStyle(
              color: AppColors.primaryOrange,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        if (firstFloor.isNotEmpty) ...[
          _buildFloorTitle('First Floor'),
          ...firstFloor.map(_buildSectionCard),
        ],
        if (secondFloor.isNotEmpty) ...[
          _buildFloorTitle('Second Floor'),
          ...secondFloor.map(_buildSectionCard),
        ],
      ];
    }).toList();
  }

  Widget _buildSectionCard(StadiumSection section) {
    return GestureDetector(
      onTap: () => _handleSectionTap(section),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        color: _selectedSection?.id == section.id
            ? AppColors.primaryOrange.withOpacity(0.12)
            : AppColors.orange10,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: _selectedSection?.id == section.id
                ? AppColors.primaryOrange
                : AppColors.orange20,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  section.id,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${section.availableSeats}/${section.totalSeats} available | ${CurrencyFormatter.formatEurPerUnit(section.price)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.primaryOrange,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloorTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  int _compareSections(StadiumSection a, StadiumSection b) {
    final floorCompare = _floorNumber(a).compareTo(_floorNumber(b));
    if (floorCompare != 0) return floorCompare;
    return _sectionSequence(a).compareTo(_sectionSequence(b));
  }

  int _floorNumber(StadiumSection section) {
    if (section.id.length < 2) return 1;
    return int.tryParse(section.id[1]) ?? 1;
  }

  int _sectionSequence(StadiumSection section) {
    if (section.id.length < 4) return 0;
    return int.tryParse(section.id.substring(2)) ?? 0;
  }

  String _standTitle(String standCode) {
    switch (standCode) {
      case 'N':
        return 'North Stand';
      case 'E':
        return 'East Stand';
      case 'S':
        return 'South Stand';
      case 'W':
        return 'West Stand';
      default:
        return '$standCode Stand';
    }
  }

  /// Build section detail view with seats
  Widget _buildSectionDetailView(
    StadiumSection section,
    List<StadiumSection> sections,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section info header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryOrange),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${section.availableSeats} seats available',
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatEurPerUnit(section.price),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Legend
          Row(
            children: [
              _buildLegendItem('Available', AppColors.primaryOrange),
              const SizedBox(width: 16),
              _buildLegendItem('Selected', AppColors.primaryOrange),
              const SizedBox(width: 16),
              _buildLegendItem('Taken', AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 20),

          // Seat grid
          Container(
            decoration: BoxDecoration(
              color: AppColors.orange20,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.textMuted),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // Staggered rows to resemble stadium seating
                Builder(builder: (context) {
                  final seatsPerRow = section.totalSeats <= 40
                      ? 8
                      : (section.totalSeats <= 100 ? 10 : 12);
                  final rows = (section.totalSeats / seatsPerRow).ceil();
                  int seatIndex = 0;

                  List<Widget> rowWidgets = [];
                  for (int r = 0; r < rows; r++) {
                    final remaining = section.totalSeats - seatIndex;
                    // Vary row lengths slightly for a more natural look
                    final thisRowCount =
                        math.min(seatsPerRow + (r % 3 == 0 ? 1 : 0), remaining);

                    List<Widget> seats = [];
                    for (int c = 0; c < thisRowCount; c++) {
                      final idx = seatIndex;
                      final isSelected = _isSeatSelected(section, idx);
                      final isAvailable = _isSeatAvailable(section, idx);

                      Color getColor() {
                        if (isSelected) return AppColors.primaryOrange;
                        if (!isAvailable) return AppColors.textMuted;
                        return AppColors.orange20;
                      }

                      seats.add(GestureDetector(
                        onTap: isAvailable
                            ? () => _handleSeatTap(section, idx)
                            : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 28,
                          height: 20,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: getColor(),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                        color: AppColors.primaryOrange
                                            .withOpacity(0.4),
                                        blurRadius: 6)
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '${idx + 1}',
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ));

                      seatIndex++;
                      if (seatIndex >= section.totalSeats) break;
                    }

                    rowWidgets.add(Padding(
                      padding: EdgeInsets.only(
                          left: (r % 2 == 1) ? 12 : 0, bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: seats,
                      ),
                    ));
                  }

                  return Column(children: rowWidgets);
                }),
                const SizedBox(height: 12),
                Text(
                  '${section.totalSeats - section.availableSeats} taken',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Selected seats from this section
          if (_selectedSeats.any((s) => s.sectionId == section.id)) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primaryOrange),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selected in this section:',
                    style: TextStyle(
                      color: AppColors.primaryOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._selectedSeats
                      .where((s) => s.sectionId == section.id)
                      .map((seat) => Text(
                            '${seat.seatNumber} • ${CurrencyFormatter.formatEur2Decimals(seat.price)}',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
                          )),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Total summary and confirm button
          if (_selectedSeats.isNotEmpty) ...[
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
                    'Total Selections:',
                    style: TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_selectedSeats.length} seats',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total: ${CurrencyFormatter.formatEur2Decimals(_totalPrice)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox.shrink(),
                    ],
                  ),
                  if (widget.bookingDiscountPercent > 0 ||
                      widget.singleFreeTicketReward) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Original: ${CurrencyFormatter.formatEur2Decimals(_subtotalPrice)}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    if (widget.singleFreeTicketReward &&
                        _selectedSeats.length > 1) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.vipOnlyReward
                            ? 'Only 1 VIP seat is free. Any extra selected seats stay paid.'
                            : 'Only 1 seat is free. Any extra selected seats stay paid.',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _showCheckoutSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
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
          ] else
            Center(
              child: Text(
                'Select up to 10 seats',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// Custom painter for stadium oval layout
class StadiumPainter extends CustomPainter {
  final List<StadiumSection> sections;
  final Set<String> selectedSectionIds;
  final Function(StadiumSection) onSectionTap;

  StadiumPainter({
    required this.sections,
    required this.selectedSectionIds,
    required this.onSectionTap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final fieldRadius = 60.0;
    final sectionRadius = 160.0;

    // Draw outer stadium background
    _drawStadiumBackground(canvas, size);

    // Draw sections in seating-map layout (top, second row, sides, bottom)
    final positions = computeSectionPositions(sections, size);
    for (final section in sections) {
      final pos = positions[section.id] ??
          Offset(center.dx + sectionRadius * math.cos(0),
              center.dy + sectionRadius * math.sin(0));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      _drawSectionBox(canvas, section, pos);
      canvas.restore();
    }

    // Draw field
    _drawField(canvas, center, fieldRadius);
  }

  void _drawStadiumBackground(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.orange10,
    );
  }

  // Removed oval-based layout in favor of seating-map layout computed by
  // `computeSectionPositions`.

  void _drawSectionBox(Canvas canvas, StadiumSection section, Offset position) {
    final isSelected = selectedSectionIds.contains(section.id);
    // Slightly larger boxes and tiered coloring to resemble seating map.
    final width = 60.0;
    final height = 36.0;

    // Decide color by price tier to match the attached map's visual tiers
    Color baseColor;
    if (section.price >= 200) {
      baseColor = AppColors.primaryOrange; // top premium blocks
    } else if (section.price >= 150) {
      baseColor = AppColors.primaryOrange; // high-tier
    } else if (section.price >= 80) {
      baseColor = AppColors.primaryOrange; // mid-tier
    } else {
      baseColor = AppColors.primaryOrange; // lower-tier / economy
    }

    final paint = Paint()
      ..color =
          isSelected ? AppColors.primaryOrange.withOpacity(0.9) : baseColor
      ..style = PaintingStyle.fill;

    final rect =
        Rect.fromCenter(center: Offset.zero, width: width, height: height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

    canvas.drawRRect(rrect, paint);

    // Border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isSelected
            ? AppColors.primaryOrange.withOpacity(0.9)
            : AppColors.orange20
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 3 : 1.5,
    );

    // Draw section label (full name) centered
    final textPainter = TextPainter(
      text: TextSpan(
        text: section.name,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    textPainter.layout(maxWidth: width - 6);
    textPainter.paint(
        canvas, Offset(-textPainter.width / 2, -textPainter.height / 2));
  }

  void _drawField(Canvas canvas, Offset center, double fieldRadius) {
    // Draw field oval
    final fieldOval = Rect.fromCenter(
      center: center,
      width: fieldRadius * 2 * 1.5,
      height: fieldRadius * 2,
    );

    canvas.drawOval(
      fieldOval,
      Paint()..color = AppColors.primaryOrange,
    );

    // Draw field markings
    _drawFieldMarkings(canvas, center, fieldRadius);
  }

  void _drawFieldMarkings(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = AppColors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Center circle
    canvas.drawCircle(center, 15, paint);

    // Center line
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.8),
      Offset(center.dx, center.dy + radius * 0.8),
      paint,
    );

    // Goal areas (simplified)
    final goalWidth = 40.0;
    final goalHeight = 60.0;

    // Left goal
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 1.2, center.dy),
        width: goalWidth,
        height: goalHeight,
      ),
      paint,
    );

    // Right goal
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx + radius * 1.2, center.dy),
        width: goalWidth,
        height: goalHeight,
      ),
      paint,
    );

    // Center dot
    canvas.drawCircle(center, 2, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(StadiumPainter oldDelegate) {
    return oldDelegate.selectedSectionIds != selectedSectionIds ||
        oldDelegate.sections.length != sections.length;
  }

  @override
  bool? hitTest(Offset position) => true;
}
