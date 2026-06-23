import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service_backend.dart';
import '../services/event_service_backend.dart';
import '../models/event.dart';
import '../widgets/wheel_overlay.dart';
import '../widgets/coin_display.dart';
import '../widgets/app_image.dart';
import '../providers/coin_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/currency_provider.dart';
import '../services/notification_service_backend.dart';
import 'event_details_screen.dart';
import 'messages_screen.dart';
import 'shop_screen.dart';
import 'reward_shop_screen.dart';
import 'my_orders_screen.dart';
import 'profile_screen.dart';
import 'wheel_screen.dart';
import 'login_screen.dart';
import '../theme/app_colors.dart';

/// HomeScreen - Main landing page with 4-tab navigation
/// Shows wheel popup on first visit for authenticated/guest users
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthServiceBackend();
  int _selectedIndex = 0;
  int _shopReloadVersion = 0;
  int _rewardReloadVersion = 0;
  int _unreadNotificationCount = 0;
  List<Event> _events = [];
  bool _eventsLoading = true;
  String _selectedEventScope = 'all'; // 'all', 'national', 'international'

  @override
  void initState() {
    super.initState();
    _events = [];
    _loadEvents();
    _loadUnreadNotificationCount();

    // Check if user is logged in, if not redirect to login
    if (!_authService.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      });
      return;
    }

    // Initialize coin provider with saved coins
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final coinProvider = context.read<CoinProvider>();

        // Initialize from local storage first
        await coinProvider.initialize();

        // Then try to sync with backend if user is logged in
        final userId = _authService.currentUser!.id;
        final backendCoins = await _authService.getUserCoins(userId);

        // Update local storage with backend value if different
        if (coinProvider.totalCoins != backendCoins && mounted) {
          await coinProvider.syncCoinsFromBackend(backendCoins);
        }
      } catch (e) {
        print('Error loading coins: $e');
      }
    });

    // Show wheel popup on page load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showWheelPopup();
    });
  }

  Future<void> _loadEvents() async {
    try {
      final backendEvents = await EventServiceBackend.getAllEvents();
      if (!mounted) return;

      setState(() {
        _events = backendEvents;
        _eventsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      print('Error loading events: $e');
      setState(() {
        _events = [];
        _eventsLoading = false;
      });
    }
  }

  Future<void> _loadUnreadNotificationCount() async {
    if (!_authService.isLoggedIn || _authService.isGuest) {
      if (!mounted) {
        return;
      }
      setState(() {
        _unreadNotificationCount = 0;
      });
      return;
    }

    try {
      final unreadCount = await NotificationServiceBackend.getUnreadCount();
      if (!mounted) {
        return;
      }

      setState(() {
        _unreadNotificationCount = unreadCount;
      });
    } catch (_) {}
  }

  Future<void> _openMessages() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const MessagesScreen()),
    );
    await _loadUnreadNotificationCount();
  }

  /// Filter events based on selected scope
  List<Event> _getFilteredEvents() {
    if (_selectedEventScope == 'all') {
      return _events;
    }
    return _events
        .where((event) => event.eventScope == _selectedEventScope)
        .toList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh wheel state when returning from other screens
    if (mounted && _authService.isLoggedIn) {
      // Wheel state will be refreshed when overlay is shown
    }
  }

  /// Show the wheel popup overlay
  void _showWheelPopup() {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.overlay,
      builder: (BuildContext context) {
        return WheelOverlay(
          isGuest: _authService.isGuest,
        );
      },
    );
  }

  /// Build events list view
  // ignore: unused_element
  Widget _buildEventsList() {
    final filteredEvents = _getFilteredEvents();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming Events',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Discover and book amazing events',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),

          // Event scope filter
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(
                    label: 'All Events',
                    value: 'all',
                    isSelected: _selectedEventScope == 'all',
                    onTap: () {
                      setState(() {
                        _selectedEventScope = 'all';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: '🇦🇱 National',
                    value: 'national',
                    isSelected: _selectedEventScope == 'national',
                    onTap: () {
                      setState(() {
                        _selectedEventScope = 'national';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    label: '🌍 International',
                    value: 'international',
                    isSelected: _selectedEventScope == 'international',
                    onTap: () {
                      setState(() {
                        _selectedEventScope = 'international';
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          // Events list
          if (_eventsLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No events found for this filter',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredEvents.length,
              itemBuilder: (context, index) {
                final event = filteredEvents[index];
                return _buildEventCard(event);
              },
            ),
        ],
      ),
    );
  }

  /// Build filter chip button
  Widget _buildFilterChip({
    required String label,
    required String value,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryOrange : AppColors.orange10,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryOrange : AppColors.orange20,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  /// Build event card widget
  Widget _buildEventCard(Event event) {
    final placeholder =
        const AppImagePlaceholder(icon: Icons.event, iconSize: 80);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => EventDetailsScreen(event: event),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event image (use asset if provided, otherwise show placeholder)
            SizedBox(
              width: double.infinity,
              height: 200,
              child: AppImage(
                imageUrl: event.imageUrl,
                fit: BoxFit.cover,
                fallback: placeholder,
              ),
            ),

            // Event info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: AppColors.primaryOrange.withOpacity(0.5)),
                    ),
                    child: Text(
                      event.category,
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Title
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Date and location
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatDate(event.dateTime),
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          event.location,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Footer: Price and rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'From',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            CurrencyProvider.formatPrice(
                                event.price, event.currency),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          // Show VIP price if available
                          if (event.vipPrice != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primaryOrange.withOpacity(0.1),
                                  border: Border.all(
                                    color: AppColors.primaryOrange
                                        .withOpacity(0.5),
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'VIP: ${CurrencyProvider.formatPrice(event.vipPrice!, event.currency)}',
                                  style: const TextStyle(
                                    color: AppColors.primaryOrange,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Row(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.star,
                                  size: 16, color: AppColors.primaryOrange),
                              const SizedBox(width: 4),
                              Text(
                                event.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AppColors.primaryOrange,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventsListPolished() {
    final filteredEvents = _getFilteredEvents();
    final featuredCount = _events.take(3).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHomeHero(featuredCount),
          const SizedBox(height: 20),
          _buildScopeSegmentedControl(),
          const SizedBox(height: 18),
          if (_eventsLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 44),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredEvents.isEmpty)
            _buildEmptyEventsState()
          else ...[
            Text(
              'Browse events',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredEvents.length,
              itemBuilder: (context, index) {
                return _buildPolishedEventCard(filteredEvents[index]);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHomeHero(int featuredCount) {
    final userName = _authService.currentUser?.username ?? 'Guest';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.darkGray,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hi, $userName',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white.withOpacity(0.74),
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            'Find your next event',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Book tickets, collect coins, and unlock rewards from one place.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white.withOpacity(0.76),
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildHeroMetric(
                icon: Icons.event_available_outlined,
                label: 'Events',
                value: _eventsLoading ? '--' : _events.length.toString(),
              ),
              const SizedBox(width: 10),
              _buildHeroMetric(
                icon: Icons.star_border_outlined,
                label: 'Featured',
                value: featuredCount.toString(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.white.withOpacity(0.10)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScopeSegmentedControl() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildScopeSegment(
            label: 'All',
            icon: Icons.grid_view_outlined,
            scope: 'all',
          ),
          _buildScopeSegment(
            label: 'National',
            icon: Icons.place_outlined,
            scope: 'national',
          ),
          _buildScopeSegment(
            label: 'International',
            icon: Icons.public_outlined,
            scope: 'international',
          ),
        ],
      ),
    );
  }

  Widget _buildScopeSegment({
    required String label,
    required IconData icon,
    required String scope,
  }) {
    final isSelected = _selectedEventScope == scope;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedEventScope = scope;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryOrange : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? AppColors.white : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color:
                        isSelected ? AppColors.white : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyEventsState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.event_busy_outlined,
              size: 42,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              'No events found for this filter',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPolishedEventCard(Event event) {
    final placeholder =
        const AppImagePlaceholder(icon: Icons.event, iconSize: 64);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => EventDetailsScreen(event: event),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: AppImage(
                    imageUrl: event.imageUrl,
                    fit: BoxFit.cover,
                    fallback: placeholder,
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _buildEventBadge(event.category),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: _buildAvailabilityPill(event),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  _buildEventMeta(
                    Icons.calendar_today_outlined,
                    _formatDate(event.dateTime),
                  ),
                  const SizedBox(height: 7),
                  _buildEventMeta(Icons.location_on_outlined, event.location),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _buildPriceBlock(event)),
                      const SizedBox(width: 12),
                      _buildRating(event.rating),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventMeta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildEventBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.primaryOrange,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildAvailabilityPill(Event event) {
    final isAvailable = event.availableTickets > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isAvailable ? AppColors.successLight : AppColors.errorLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isAvailable ? '${event.availableTickets} left' : 'Sold out',
        style: TextStyle(
          color: isAvailable ? AppColors.success : AppColors.error,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPriceBlock(Event event) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'From',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
        ),
        Text(
          CurrencyProvider.formatPrice(event.price, event.currency),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
        if (event.vipPrice != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'VIP ${CurrencyProvider.formatPrice(event.vipPrice!, event.currency)}',
              style: const TextStyle(
                color: AppColors.primaryOrange,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRating(double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.star, size: 16, color: AppColors.primaryOrange),
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: AppColors.primaryOrange,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Format date for display
  String _formatDate(DateTime dateTime) {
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
    return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;
    final screens = [
      _buildEventsListPolished(),
      ShopScreen(key: ValueKey('shop-$_shopReloadVersion')),
      RewardShopScreen(key: ValueKey('reward-$_rewardReloadVersion')),
      const WheelScreenTab(),
      const MyOrdersScreen(),
      const ProfileScreen(),
    ];

    return WillPopScope(
      onWillPop: () async {
        // Prevent accidental logout
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'AnticoEvent',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                onPressed: _authService.isGuest ? null : _openMessages,
                tooltip: 'Messages',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.textPrimary,
                    ),
                    if (_unreadNotificationCount > 0)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            _unreadNotificationCount > 99
                                ? '99+'
                                : _unreadNotificationCount.toString(),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(child: CoinDisplay()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GestureDetector(
                onTap: currentUser != null
                    ? () {
                        setState(() {
                          _selectedIndex =
                              5; // Navigate to Profile tab (index 5)
                        });
                      }
                    : null,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (currentUser?.profilePictureUrl != null)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryOrange,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.network(
                              currentUser!.profilePictureUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: AppColors.textMuted,
                                  child: const Icon(
                                    Icons.person,
                                    color: AppColors.white,
                                    size: 16,
                                  ),
                                );
                              },
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.textMuted,
                            border: Border.all(
                              color: AppColors.primaryOrange,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: AppColors.white,
                            size: 16,
                          ),
                        ),
                      const SizedBox(width: 8),
                      Text(
                        currentUser?.username ?? 'Guest',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: screens[_selectedIndex],
        bottomNavigationBar: Consumer<CartProvider>(
          builder: (context, cartProvider, child) {
            return BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.surface,
              selectedItemColor: AppColors.primaryOrange,
              unselectedItemColor: AppColors.textMuted,
              selectedLabelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              showUnselectedLabels: true,
              currentIndex: _selectedIndex,
              onTap: (index) {
                if (index == 0) {
                  _loadEvents();
                } else if (index == 1) {
                  _shopReloadVersion++;
                } else if (index == 2) {
                  _rewardReloadVersion++;
                }
                _loadUnreadNotificationCount();
                setState(() {
                  _selectedIndex = index;
                });
              },
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: _buildShopIcon(cartProvider.cartItemCount),
                  label: 'Shop',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.card_giftcard),
                  label: 'Rewards',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.casino),
                  label: 'Wheel',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.local_shipping_outlined),
                  label: 'Orders',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Build shop icon with cart badge
  Widget _buildShopIcon(int cartCount) {
    return Stack(
      children: [
        const Icon(Icons.shopping_bag),
        if (cartCount > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange,
                borderRadius: BorderRadius.circular(6),
              ),
              constraints: const BoxConstraints(
                minWidth: 12,
                minHeight: 12,
              ),
              child: Text(
                cartCount > 99 ? '99+' : cartCount.toString(),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

/// Wheel Screen Tab - Accessible from home navigation
class WheelScreenTab extends StatelessWidget {
  const WheelScreenTab({super.key});

  @override
  Widget build(BuildContext context) {
    return WheelScreen(
      isGuestOnly: false,
      onWheelComplete: () {
        // Navigate to login page for guests
        Navigator.of(context).pushReplacementNamed('/login');
      },
    );
  }
}

/// Wheel Preview Widget for home popup
class WheelPreview extends StatelessWidget {
  final bool isGuest;

  const WheelPreview({
    Key? key,
    required this.isGuest,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        children: [
          Text(
            'Your Possible Rewards:',
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildRewardBadge(
                Icons.monetization_on,
                '10 Coins',
                isGuest,
              ),
              _buildRewardBadge(
                Icons.monetization_on,
                '15 Coins',
                isGuest,
              ),
              _buildRewardBadge(
                Icons.monetization_on,
                '20 Coins',
                isGuest,
              ),
              _buildRewardBadge(
                Icons.monetization_on,
                '50 Coins',
                isGuest,
              ),
            ],
          ),
          if (isGuest)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AppColors.primaryOrange.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  '⚠️ Guests always get "Try Again Tomorrow"',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRewardBadge(IconData icon, String label, bool isGuest) {
    return Container(
      decoration: BoxDecoration(
        color: isGuest
            ? AppColors.orange20
            : AppColors.primaryOrange.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isGuest
              ? AppColors.textMuted
              : AppColors.primaryOrange.withOpacity(0.5),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.textPrimary),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
