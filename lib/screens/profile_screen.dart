import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service_backend.dart';
import '../services/event_service_backend.dart';
import '../providers/coin_provider.dart';
import '../providers/cart_provider.dart';
import '../models/user.dart';
import '../models/booking.dart';
import '../models/event.dart';
import '../models/product_order.dart';
import 'login_screen.dart';
import 'messages_screen.dart';
import 'package:provider/provider.dart';
import '../services/product_order_service_backend.dart';
import '../theme/app_colors.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_image.dart';

/// ProfileScreen - Shows user profile, booked tickets, and rewards
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthServiceBackend();
  late User? _user;
  List<Booking> _bookings = [];
  List<ProductOrder> _productOrders = [];
  List<Event> _attendedEvents = [];
  Set<String> _confirmingAttendanceIds = <String>{};
  Set<String> _processingOrderIds = <String>{};
  int _spinStreak = 0;
  int _reviewCount = 0;
  bool _isLoading = true;
  Map<String, Event> _eventCache = {}; // Cache for event details

  @override
  void initState() {
    super.initState();
    _user = _authService.currentUser;
    _loadUserData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh profile data whenever we return to this screen
    _loadUserData();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadUserData();
  }

  @override
  void deactivate() {
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    // Refresh when returning to this screen
    if (mounted) {
      _loadUserData();
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    // Refresh on hot reload
    _loadUserData();
  }

  String _formatSeatNumbers(List<SeatSelection> seats) {
    final labels = seats
        .map((seat) => seat.seatNumber?.trim().isNotEmpty == true
            ? seat.seatNumber!
            : seat.sectionName)
        .where((label) => label.trim().isNotEmpty)
        .toList();
    if (labels.isEmpty) {
      return 'Seats selected';
    }
    return 'Seats: ${labels.join(', ')}';
  }

  String _formatBookedSections(List<SeatSelection> seats) {
    final sections = seats
        .map((seat) => seat.sectionId.trim())
        .where((section) => section.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    if (sections.isEmpty) {
      return '';
    }
    return 'Sections: ${sections.join(', ')}';
  }

  String _formatBookingMadeAt(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at $hour:$minute';
  }

  String _formatEventDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} • ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  bool _isAlreadyAttended(String eventId) {
    return _attendedEvents.any((event) => event.id == eventId);
  }

  bool _canConfirmAttendance(Booking booking) {
    if (booking.status == BookingStatus.cancelled ||
        booking.status == BookingStatus.completed) {
      return false;
    }

    final event = _eventCache[booking.eventId];
    if (event == null || event.isUpcoming) {
      return false;
    }

    return !_isAlreadyAttended(booking.eventId);
  }

  String? _attendanceActionLabel(Booking booking) {
    if (booking.status == BookingStatus.cancelled) {
      return null;
    }

    if (booking.status == BookingStatus.completed ||
        _isAlreadyAttended(booking.eventId)) {
      return 'Added to attended events';
    }

    final event = _eventCache[booking.eventId];
    if (event == null) {
      return null;
    }

    if (event.isUpcoming) {
      return null;
    }

    return 'Confirm attended event';
  }

  bool _attendanceActionEnabled(Booking booking) {
    return _canConfirmAttendance(booking);
  }

  IconData _attendanceActionIcon(Booking booking) {
    if (booking.status == BookingStatus.completed ||
        _isAlreadyAttended(booking.eventId)) {
      return Icons.check_circle_outline;
    }

    return Icons.verified_outlined;
  }

  Future<void> _confirmAttendance(Booking booking) async {
    setState(() {
      _confirmingAttendanceIds = {
        ..._confirmingAttendanceIds,
        booking.id,
      };
    });

    try {
      await _authService.confirmAttendance(booking.id);
      final refreshedBookings = await _authService.getUserBookings();
      final refreshedAttendedEvents = await _authService.getAttendedEvents();

      if (!mounted) return;
      setState(() {
        _bookings = refreshedBookings;
        _attendedEvents = refreshedAttendedEvents;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${booking.eventTitle ?? 'Event'} moved to Attended Events',
          ),
          backgroundColor: AppColors.primaryOrange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _confirmingAttendanceIds = Set<String>.from(_confirmingAttendanceIds)
            ..remove(booking.id);
        });
      }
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

  Future<void> _refreshOrdersOnly() async {
    try {
      final orders = await ProductOrderServiceBackend.getMyOrders();
      if (!mounted) return;
      setState(() {
        _productOrders = orders;
      });
    } catch (_) {}
  }

  Future<void> _confirmOrderReceipt(ProductOrder order) async {
    setState(() {
      _processingOrderIds = {..._processingOrderIds, order.id};
    });

    try {
      await ProductOrderServiceBackend.confirmReceived(order.id);
      await _refreshOrdersOnly();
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
          _processingOrderIds = Set<String>.from(_processingOrderIds)
            ..remove(order.id);
        });
      }
    }
  }

  Future<void> _openOrderIssueDialog(ProductOrder order) async {
    final issueMessage = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _OrderIssueDialog(orderId: order.id),
    );

    if ((issueMessage ?? '').trim().isEmpty) {
      return;
    }

    setState(() {
      _processingOrderIds = {..._processingOrderIds, order.id};
    });

    try {
      await ProductOrderServiceBackend.reportIssue(
        orderId: order.id,
        issueMessage: issueMessage!.trim(),
      );
      await _refreshOrdersOnly();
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
          _processingOrderIds = Set<String>.from(_processingOrderIds)
            ..remove(order.id);
        });
      }
    }
  }

  String _formatShortDateTime(DateTime? value) {
    if (value == null) {
      return 'Unknown date';
    }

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
                color:
                    isClosed ? Colors.green.shade900 : Colors.blue.shade900,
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
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openMessagesInbox,
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color:
                      isClosed ? Colors.green.shade300 : Colors.blue.shade300,
                ),
                foregroundColor:
                    isClosed ? Colors.green.shade800 : Colors.blue.shade800,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              icon: const Icon(Icons.notifications_outlined, size: 18),
              label: const Text('View Messages'),
            ),
          ),
        ],
      ),
    );
  }

  /// Load user data from backend
  Future<void> _loadUserData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    User? refreshedUser = _authService.currentUser;
    if (refreshedUser != null && !refreshedUser.isGuest) {
      try {
        refreshedUser = await _authService.refreshCurrentUser();
      } catch (e) {
        print('Failed to refresh current user: $e');
      }
    }

    List<Booking> bookings = [];
    List<ProductOrder> productOrders = [];
    List<Event> attendedEvents = [];
    int spinStreak = 0;
    int reviewCount = 0;

    try {
      bookings = await _authService.getUserBookings();
    } catch (e) {
      print('Failed to load bookings: $e');
    }

    try {
      productOrders = await ProductOrderServiceBackend.getMyOrders();
    } catch (e) {
      print('Failed to load product orders: $e');
    }

    try {
      await _authService.getUserRewards();
    } catch (e) {
      print('Failed to load rewards: $e');
    }

    try {
      attendedEvents = await _authService.getAttendedEvents();
    } catch (e) {
      print('Failed to load attended events: $e');
    }

    try {
      spinStreak = await _authService.getSpinStreak();
    } catch (e) {
      print('Failed to load spin streak: $e');
    }

    try {
      reviewCount = await _authService.getUserReviewCount();
    } catch (e) {
      print('Failed to load review count: $e');
    }

    // Load event details for all bookings
    Map<String, Event> eventCache = {};
    for (var booking in bookings) {
      if (!eventCache.containsKey(booking.eventId)) {
        try {
          final event = await EventServiceBackend.getEventById(booking.eventId);
          if (event != null) {
            eventCache[booking.eventId] = event;
          }
        } catch (e) {
          print('Failed to load event ${booking.eventId}: $e');
        }
      }
    }

    // Also sync coins from backend
    if (_user != null) {
      try {
        final backendCoins = await _authService.getUserCoins(_user!.id);
        // Update the coin provider with backend data
        if (mounted) {
          context.read<CoinProvider>().syncCoinsFromBackend(backendCoins);
        }
      } catch (e) {
        print('Failed to sync coins from backend: $e');
      }
    }

    if (mounted) {
      setState(() {
        _user = refreshedUser;
        _bookings = bookings;
        _productOrders = productOrders;
        _attendedEvents = attendedEvents;
        _spinStreak = spinStreak;
        _reviewCount = reviewCount;
        _eventCache = eventCache;
        _isLoading = false;
      });
    }
  }

  /// Handle logout
  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text(
          'Logout',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              context.read<CartProvider>().resetLocal();
              await context.read<CoinProvider>().reset();
              _authService.logout();
              if (!context.mounted) return;
              Navigator.pop(context);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            child:
                const Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.white,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryOrange,
          ),
        ),
      );
    }

    final isGuest = _user?.isGuest ?? false;

    // Show simplified guest profile
    if (isGuest) {
      return Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                // Guest avatar
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primaryOrange.withOpacity(0.8),
                        AppColors.primaryOrange,
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    size: 60,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 24),

                // Guest text
                Text(
                  'Browse as Guest',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  'Create an account to enjoy exclusive features',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Benefits list
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.orange10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.orange20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBenefitItem('💾 Save your bookings'),
                      const SizedBox(height: 12),
                      _buildBenefitItem('👤 Build your profile'),
                      const SizedBox(height: 12),
                      _buildBenefitItem('🎡 Daily spin rewards'),
                      const SizedBox(height: 12),
                      _buildBenefitItem('💳 Special discounts'),
                      const SizedBox(height: 12),
                      _buildBenefitItem('🏆 Loyalty rewards'),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Sign in button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: const Text('Sign In Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Logout button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _handleLogout,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Exit Guest Mode',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      );
    }

    // Original profile for logged-in users
    return Scaffold(
      backgroundColor: AppColors.white,
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        color: AppColors.primaryOrange,
        backgroundColor: AppColors.orange10,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile header
              _buildProfileHeader(),
              const SizedBox(height: 32),

              // Booked tickets section
              Text(
                'My Bookings',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              if (_bookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.orange10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.orange20),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.confirmation_number_outlined,
                          size: 48, color: AppColors.textSecondary),
                      const SizedBox(height: 16),
                      Text(
                        'No bookings yet',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _bookings.length,
                  itemBuilder: (context, index) {
                    final booking = _bookings[index];
                    final event = _eventCache[booking.eventId];
                    final attendanceActionLabel =
                        _attendanceActionLabel(booking);
                    final canConfirmAttendance =
                        _attendanceActionEnabled(booking);
                    final isConfirmingAttendance =
                        _confirmingAttendanceIds.contains(booking.id);
                    final eventTitle =
                        (event?.title != null && event!.title.isNotEmpty)
                            ? event.title
                            : ((booking.eventTitle?.trim().isNotEmpty ?? false)
                                ? booking.eventTitle!
                                : 'Event');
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  eventTitle,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.textPrimary.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: AppColors.primaryOrange
                                        .withOpacity(0.5),
                                  ),
                                ),
                                child: Text(
                                  booking.status.toString().split('.')[1],
                                  style: TextStyle(
                                    color: AppColors.primaryOrange,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            booking.summary,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Booked on ${_formatBookingMadeAt(booking.bookedAt)}',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (event != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _formatEventDateTime(event.dateTime),
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              event.location,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (booking.selectedSeats != null &&
                              booking.selectedSeats!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              _formatBookedSections(booking.selectedSeats!),
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatSeatNumbers(booking.selectedSeats!),
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tickets',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${booking.ticketCount}',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatEur2Decimals(
                                        booking.totalPrice),
                                    style: const TextStyle(
                                      color: AppColors.primaryOrange,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Booked',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${booking.bookedAt.day}/${booking.bookedAt.month}',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (attendanceActionLabel != null) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: canConfirmAttendance &&
                                        !isConfirmingAttendance
                                    ? () => _confirmAttendance(booking)
                                    : null,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: canConfirmAttendance
                                        ? AppColors.primaryOrange
                                        : AppColors.orange20,
                                  ),
                                  foregroundColor: canConfirmAttendance
                                      ? AppColors.primaryOrange
                                      : AppColors.textMuted,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                icon: isConfirmingAttendance
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(_attendanceActionIcon(booking)),
                                label: Text(
                                  isConfirmingAttendance
                                      ? 'Confirming attendance...'
                                      : attendanceActionLabel,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 32),

              Text(
                'My Orders',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              _buildProductOrdersSection(),
              const SizedBox(height: 32),

              // Attended Events section
              Text(
                'Attended Events',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              if (_bookings.any(_canConfirmAttendance)) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.orange10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.orange20),
                  ),
                  child: Text(
                    'If a past booking is missing here, use "Confirm attended event" in My Bookings.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              _buildAttendedEventsSection(),
              const SizedBox(height: 32),

              // Logout button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _handleLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.errorLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: AppColors.error),
                    ),
                  ),
                  child: Text(
                    'Logout',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Build benefit item for guest profile
  Widget _buildBenefitItem(String text) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  /// Build profile header section
  Widget _buildProfileHeader() {
    final isGuest = _user?.isGuest ?? true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryOrange, AppColors.primaryOrange],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 48,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // User info
          Text(
            _user?.username ?? 'Guest User',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _user?.email ?? 'guest@anticoplatform.com',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          if (!isGuest) ...[
            const SizedBox(height: 8),
            Text(
              _user?.phone ?? 'No phone',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Guest badge if applicable
          if (isGuest)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.textPrimary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
                border:
                    Border.all(color: AppColors.primaryOrange.withOpacity(0.5)),
              ),
              child: Text(
                'Guest User',
                style: TextStyle(
                  color: AppColors.primaryOrange,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                label: 'Bookings',
                value: '${_bookings.length}',
              ),
              Divider(
                color: AppColors.orange20,
                indent: 0,
                height: 40,
              ),
              _buildStatItem(
                label: 'Reviews',
                value: '$_reviewCount',
              ),
              Divider(
                color: AppColors.orange20,
                indent: 0,
                height: 40,
              ),
              _buildStatItem(
                label: 'Spin Streak',
                value: '$_spinStreak',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build stat item
  Widget _buildStatItem({required String label, required String value}) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildProductOrdersSection() {
    if (_productOrders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Column(
          children: [
            Icon(Icons.shopping_bag_outlined,
                size: 48, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'No product orders yet',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _productOrders.length,
      itemBuilder: (context, index) {
        final order = _productOrders[index];
        final isProcessing = _processingOrderIds.contains(order.id);
        final itemSummary = order.items
            .map((item) => '${item.productTitle} x${item.quantity}')
            .join(', ');
        final paymentLabel = order.paymentMethod == 'cash_on_delivery'
            ? 'Cash on Delivery'
            : 'Card';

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: AppColors.primaryOrange.withOpacity(0.5),
                      ),
                    ),
                    child: Text(
                      order.status,
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Payment: $paymentLabel',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              if ((order.shippingMethod ?? '').isNotEmpty ||
                  (order.shippingCountry ?? '').isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Shipping: ${order.shippingMethod ?? 'Standard'} • ${order.shippingCountry ?? 'Unknown'}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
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
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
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
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppColors.primaryOrange),
                            foregroundColor: AppColors.primaryOrange,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: isProcessing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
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
                            side: BorderSide(color: AppColors.error),
                            foregroundColor: AppColors.error,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.support_agent_outlined),
                          label: const Text('Open Issue Ticket'),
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
                )
              else if (order.status.toLowerCase() == 'issue_reported')
                Text(
                  order.ticketStatus.toLowerCase() == 'closed'
                      ? 'Issue ticket closed'
                      : (order.ticketAdminReply ?? '').trim().isNotEmpty
                          ? 'Support replied to your ticket'
                          : 'Issue ticket opened',
                  style: TextStyle(
                    color: order.ticketStatus.toLowerCase() == 'closed'
                        ? Colors.green.shade700
                        : (order.ticketAdminReply ?? '').trim().isNotEmpty
                            ? Colors.blue.shade700
                            : AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Items',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        '${order.items.fold<int>(0, (sum, item) => sum + item.quantity)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatEur2Decimals(order.totalAmount),
                        style: const TextStyle(
                          color: AppColors.primaryOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ordered',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        '${order.createdAt.day}/${order.createdAt.month}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build attended events section with event icons
  Widget _buildAttendedEventsSection() {
    if (_attendedEvents.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Column(
          children: [
            Icon(Icons.event_outlined, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'No events attended yet',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _attendedEvents.map((event) {
        return SizedBox(
          width: 110,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Event image/icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.orange20, width: 1),
                  color: AppColors.orange10,
                ),
                child: event.imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(
                          imageUrl: event.imageUrl,
                          fit: BoxFit.cover,
                          fallback: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primaryOrange.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.event,
                              color: AppColors.primaryOrange,
                              size: 40,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.event,
                          color: AppColors.primaryOrange,
                          size: 40,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                event.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if ((event.reviewVerificationCode ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                _buildReviewCodeChip(
                  label: 'Event review',
                  code: event.reviewVerificationCode!,
                  compact: true,
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReviewCodeChip({
    required String label,
    required String code,
    bool compact = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _copyReviewCode(label, code),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 6 : 8,
        ),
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
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: compact ? 9 : 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              code,
              style: TextStyle(
                color: AppColors.primaryOrange,
                fontWeight: FontWeight.bold,
                fontSize: compact ? 10 : 11,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 2),
              Text(
                'Tap to copy',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 9,
                ),
              ),
            ],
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
        duration: const Duration(seconds: 2),
      ),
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
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Describe what went wrong with order #${widget.orderId}.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText:
                    'Example: package never arrived or item arrived broken',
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
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
          ),
          child: const Text(
            'Open Ticket',
            style: TextStyle(color: AppColors.white),
          ),
        ),
      ],
    );
  }
}
