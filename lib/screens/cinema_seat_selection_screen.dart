import 'package:flutter/material.dart';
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

/// CinemaSeatSelectionScreen - Dedicated screen for cinema seat selection
/// Shows seats in a proper cinema layout with more space
class CinemaSeatSelectionScreen extends StatefulWidget {
  final Event event;
  final Function(List<SeatSelection>) onSeatsSelected;
  final double bookingDiscountPercent;
  final bool singleFreeTicketReward;
  final bool vipOnlyReward;
  final String? rewardLabel;
  final Future<void> Function()? onRewardConsumed;

  const CinemaSeatSelectionScreen({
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
  State<CinemaSeatSelectionScreen> createState() =>
      _CinemaSeatSelectionScreenState();
}

class _CinemaSeatSelectionScreenState extends State<CinemaSeatSelectionScreen> {
  final List<SeatSelection> _selectedSeats = [];
  final _authService = AuthServiceBackend();

  @override
  void initState() {
    super.initState();
    _loadReservedSeats();
  }

  /// Handle seat tap
  void _handleSeatTap(CinemaSection section, int row, int seat) {
    if (widget.vipOnlyReward && !section.isVIP) {
      _showVipSeatRequiredMessage();
      return;
    }

    setState(() {
      final seatNumber =
          'Row ${String.fromCharCode(65 + row)}, Seat ${seat + 1}';
      final existingIndex = _selectedSeats.indexWhere(
          (s) => s.sectionId == section.id && s.seatNumber == seatNumber);

      if (existingIndex >= 0) {
        // Deselect
        _selectedSeats.removeAt(existingIndex);
      } else if (_selectedSeats.length < 5) {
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
  bool _isSeatSelected(CinemaSection section, int row, int seat) {
    final seatNumber = 'Row ${String.fromCharCode(65 + row)}, Seat ${seat + 1}';
    return _selectedSeats
        .any((s) => s.sectionId == section.id && s.seatNumber == seatNumber);
  }

  /// Check seat availability map
  bool _isSeatAvailable(CinemaSection section, int row, int seat) {
    if (row < 0 || row >= section.rows) return false;
    if (seat < 0 || seat >= section.seatsPerRow) return false;
    return section.seatAvailability[row][seat];
  }

  /// Parse seat label into row/seat indexes (used to update availability)
  List<int>? _parseSeatCoordinates(String? seatLabel) {
    if (seatLabel == null || seatLabel.isEmpty) return null;
    final rowMatch = RegExp(r'Row\s+([A-Z])').firstMatch(seatLabel);
    final seatMatch = RegExp(r'Seat\s+(\d+)').firstMatch(seatLabel);
    if (rowMatch == null || seatMatch == null) return null;
    final rowChar = rowMatch.group(1);
    final seatNumber = int.tryParse(seatMatch.group(1)!);
    if (rowChar == null || seatNumber == null) return null;
    final rowIndex = rowChar.codeUnitAt(0) - 65;
    return [rowIndex, seatNumber - 1];
  }

  CinemaSection? _findCinemaSection(
      String sectionId, List<CinemaSection> sections) {
    for (final section in sections) {
      if (section.id == sectionId) return section;
    }
    return null;
  }

  Future<void> _loadReservedSeats() async {
    final eventId = widget.event.id;
    final sections = widget.event.cinemaSections;
    if (sections == null) return;

    final stored =
        await SeatReservationStorage().loadSectionReservations(eventId);
    if (!mounted || stored.isEmpty) return;

    setState(() {
      for (final entry in stored.entries) {
        final section = _findCinemaSection(entry.key, sections);
        if (section == null) continue;
        for (final seatCode in entry.value) {
          final row = seatCode ~/ 100;
          final seatIndex = seatCode % 100;
          if (row < 0 || row >= section.rows) continue;
          if (seatIndex < 0 || seatIndex >= section.seatsPerRow) continue;
          section.seatAvailability[row][seatIndex] = false;
        }
      }
    });
  }

  Future<void> _markSelectedSeatsAsTaken() async {
    final sections = widget.event.cinemaSections;
    if (sections == null || _selectedSeats.isEmpty) return;

    final Map<String, List<int>> additions = {};
    final eventId = widget.event.id;

    for (final seat in _selectedSeats) {
      final coords = _parseSeatCoordinates(seat.seatNumber);
      if (coords == null) continue;
      final row = coords[0];
      final seatIndex = coords[1];
      if (row < 0 || seatIndex < 0) continue;

      final section = _findCinemaSection(seat.sectionId, sections);
      if (section == null) continue;
      if (row >= section.rows || seatIndex >= section.seatsPerRow) continue;
      section.seatAvailability[row][seatIndex] = false;
      additions.putIfAbsent(section.id, () => []).add(row * 100 + seatIndex);
    }

    if (additions.isEmpty) return;
    final storage = SeatReservationStorage();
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
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Select Your Seats',
          style: TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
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
            // Screen representation
            Center(
              child: Column(
                children: [
                  Container(
                    width: MediaQuery.of(context).size.width - 60,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.orange10,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(60),
                        topRight: Radius.circular(60),
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'SCREEN',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),

            // Seat sections
            ...(widget.event.cinemaSections ?? []).map((section) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: section.isVIP
                            ? AppColors.primaryOrange.withOpacity(0.2)
                            : AppColors.orange10,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: section.isVIP
                              ? AppColors.primaryOrange
                              : AppColors.primaryOrange,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              if (section.isVIP)
                                Icon(Icons.star,
                                    size: 18, color: AppColors.primaryOrange),
                              const SizedBox(width: 8),
                              Text(
                                section.name,
                                style: TextStyle(
                                  color: section.isVIP
                                      ? AppColors.primaryOrange
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            CurrencyFormatter.formatEur2Decimals(section.price),
                            style: TextStyle(
                              color: section.isVIP
                                  ? AppColors.primaryOrange
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Seats grid
                    ...List.generate(section.rows, (rowIndex) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Row label
                            SizedBox(
                              width: 30,
                              child: Center(
                                child: Text(
                                  String.fromCharCode(65 + rowIndex),
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Seats
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 0,
                                alignment: WrapAlignment.center,
                                children: List.generate(
                                  section.seatsPerRow,
                                  (seatIndex) {
                                    final isSelected = _isSeatSelected(
                                        section, rowIndex, seatIndex);
                                    final isAvailable = _isSeatAvailable(
                                        section, rowIndex, seatIndex);
                                    final canTap = isAvailable &&
                                        (_selectedSeats.length < 5 ||
                                            isSelected);

                                    return GestureDetector(
                                      onTap: canTap
                                          ? () => _handleSeatTap(
                                              section, rowIndex, seatIndex)
                                          : null,
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.primaryOrange
                                              : isAvailable
                                                  ? AppColors.orange20
                                                  : AppColors.textMuted
                                                      .withOpacity(0.35),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          border: Border.all(
                                            color: isSelected
                                                ? AppColors.white
                                                : isAvailable
                                                    ? AppColors.textMuted
                                                    : AppColors.textMuted
                                                        .withOpacity(0.6),
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${seatIndex + 1}',
                                            style: TextStyle(
                                              color: isSelected
                                                  ? AppColors.white
                                                  : isAvailable
                                                      ? AppColors.textMuted
                                                      : AppColors.textMuted
                                                          .withOpacity(0.6),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }).toList(),

            const SizedBox(height: 20),

            // Legend
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.orange10,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.orange20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.orange20,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Available',
                        style: TextStyle(
                            color: AppColors.textPrimary, fontSize: 12),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Selected',
                        style: TextStyle(
                            color: AppColors.textPrimary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Selected seats info
            if (_selectedSeats.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.primaryOrange.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selected Seats (${_selectedSeats.length})',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._selectedSeats.map((seat) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${seat.sectionName} - ${seat.seatNumber}',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatEur2Decimals(
                                    seat.price),
                                style: const TextStyle(
                                  color: AppColors.primaryOrange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatEur2Decimals(_totalPrice),
                          style: const TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (widget.bookingDiscountPercent > 0 ||
                        widget.singleFreeTicketReward) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Original',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatEur2Decimals(
                                _subtotalPrice),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ),
                      if (widget.singleFreeTicketReward &&
                          _selectedSeats.length > 1) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.vipOnlyReward
                              ? 'Only 1 VIP seat is free. Any extra selected seats stay paid.'
                              : 'Only 1 seat is free. Any extra selected seats stay paid.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 24),

            // Confirm booking button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _showCheckoutSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Checkout',
                  style: TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
