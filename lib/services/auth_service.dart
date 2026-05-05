import '../models/user.dart';
import '../models/booking.dart';
import '../models/reward.dart';
import '../models/event.dart';

/// AuthService handles user authentication and local storage
/// Uses in-memory storage for mock implementation (no Firebase)
class AuthService {
  // Singleton instance
  static final AuthService _instance = AuthService._internal();

  // In-memory storage for users
  final Map<String, User> _users = {};

  // Bookings storage: userId -> List<Booking>
  final Map<String, List<Booking>> _bookings = {};

  // Rewards storage: userId -> List<Reward>
  final Map<String, List<Reward>> _rewards = {};

  // Wheel spins storage: userId -> DateTime of last spin
  final Map<String, DateTime> _lastWheelSpins = {};

  // Current logged in user
  User? _currentUser;

  AuthService._internal() {
    // Initialize with in-memory storage
  }

  /// Get the singleton instance
  factory AuthService() {
    return _instance;
  }

  // ===== Authentication Methods =====

  /// Register a new user
  /// Returns null if registration fails, User object if successful
  User? registerUser({
    required String email,
    required String username,
    required String phone,
    required String password,
  }) {
    // Validate inputs
    if (email.isEmpty || username.isEmpty || phone.isEmpty || password.isEmpty) {
      return null;
    }

    // Check if email already exists
    if (_users.containsKey(email)) {
      return null;
    }

    // Create new user
    final newUser = User(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      username: username,
      phone: phone,
      password: password,
      registeredAt: DateTime.now(),
    );

    // Store user
    _users[email] = newUser;
    _bookings[newUser.id] = [];
    _rewards[newUser.id] = [];
    
    // Set as current user after registration
    _currentUser = newUser;

    return newUser;
  }

  /// Login user with email and password
  /// Returns null if login fails, User object if successful
  User? loginUser({required String email, required String password}) {
    final user = _users[email];

    // Verify email and password
    if (user != null && user.password == password) {
      _currentUser = user;
      return user;
    }

    return null;
  }

  /// Login as guest user
  User loginAsGuest() {
    final guestUser = User.guest();
    _currentUser = guestUser;
    _bookings[guestUser.id] = [];
    _rewards[guestUser.id] = [];
    return guestUser;
  }

  /// Logout current user
  void logout() {
    _currentUser = null;
  }

  /// Get current logged in user
  User? get currentUser => _currentUser;

  /// Check if user is logged in
  bool get isLoggedIn => _currentUser != null;

  /// Check if current user is a guest
  bool get isGuest => _currentUser?.isGuest ?? false;

  // ===== Booking Methods =====

  /// Book tickets for an event
  /// Returns booking if successful, null otherwise
  /// Supports both quantity-based (festivals) and seat-based (sports/cinema) bookings
  Booking? bookTickets({
    required String eventId,
    String? eventTitle,
    required int ticketCount,
    required double totalPrice,
    List<SeatSelection>? selectedSeats,
    bool? isVIPTicket,
  }) {
    if (_currentUser == null) return null;

    // Check max 5 tickets per user per event
    final existingBooking = _bookings[_currentUser!.id]
        ?.where((b) => b.eventId == eventId)
        .fold<int>(0, (sum, b) => sum + b.ticketCount);

    if ((existingBooking ?? 0) + ticketCount > 5) {
      return null; // Exceeds maximum allowed
    }

    // Create booking with optional seat/VIP data
    final booking = Booking(
      id: 'booking_${DateTime.now().millisecondsSinceEpoch}',
      userId: _currentUser!.id,
      eventId: eventId,
      eventTitle: eventTitle,
      ticketCount: ticketCount,
      totalPrice: totalPrice,
      bookedAt: DateTime.now(),
      selectedSeats: selectedSeats,
      isVIPTicket: isVIPTicket,
    );

    // Store booking
    if (!_bookings.containsKey(_currentUser!.id)) {
      _bookings[_currentUser!.id] = [];
    }
    _bookings[_currentUser!.id]!.add(booking);

    return booking;
  }

  /// Get all bookings for current user
  List<Booking> getUserBookings() {
    if (_currentUser == null) return [];
    return _bookings[_currentUser!.id] ?? [];
  }

  /// Get total tickets booked for specific event by current user
  int getTicketsBookedForEvent(String eventId) {
    if (_currentUser == null) return 0;

    final bookings = _bookings[_currentUser!.id] ?? [];
    return bookings
        .where((b) => b.eventId == eventId)
        .fold<int>(0, (sum, b) => sum + b.ticketCount);
  }

  // ===== Reward Methods =====

  /// Add a reward to current user
  void addReward(Reward reward) {
    if (_currentUser == null) return;

    if (!_rewards.containsKey(_currentUser!.id)) {
      _rewards[_currentUser!.id] = [];
    }
    _rewards[_currentUser!.id]!.add(reward);
  }

  /// Get all rewards for current user
  List<Reward> getUserRewards() {
    if (_currentUser == null) return [];
    return _rewards[_currentUser!.id] ?? [];
  }

  // ===== Wheel Spin Methods =====

  /// Check if user can spin the wheel today
  /// Returns true if user hasn't spun in the last 24 hours, false otherwise
  bool canSpinWheel() {
    if (_currentUser == null) return true;

    final lastSpin = _lastWheelSpins[_currentUser!.id];
    if (lastSpin == null) return true; // First time spinning

    // Check if 24 hours have passed since last spin
    final now = DateTime.now();
    final difference = now.difference(lastSpin);
    
    // Return true if more than 24 hours have passed
    return difference.inHours >= 24;
  }

  /// Record a wheel spin for the current user
  void recordWheelSpin() {
    if (_currentUser == null) return;
    
    final now = DateTime.now();
    _lastWheelSpins[_currentUser!.id] = now;
    
    // Update spin streak
    _updateSpinStreak(now);
  }

  /// Update spin streak based on last spin date
  void _updateSpinStreak(DateTime currentSpinDate) {
    if (_currentUser == null) return;
    
    final lastSpinDate = _currentUser!.lastSpinDate;
    int newStreak = _currentUser!.spinStreak + 1;
    
    // If user hasn't spun before, start streak at 1
    if (lastSpinDate == null) {
      newStreak = 1;
    } else {
      // Check if spin is consecutive (within 24-48 hours window)
      final daysBetween = currentSpinDate.difference(lastSpinDate).inDays;
      
      if (daysBetween != 1) {
        // Streak broken - reset to 1
        newStreak = 1;
      } else {
        // Streak continues
        newStreak = _currentUser!.spinStreak + 1;
      }
    }
    
    // Update user with new spin streak and current date
    _currentUser = _currentUser!.copyWith(
      spinStreak: newStreak,
      lastSpinDate: currentSpinDate,
    );
    
    // Update in storage
    _users[_currentUser!.email] = _currentUser!;
  }

  /// Get current spin streak for current user
  int getSpinStreak() {
    if (_currentUser == null) return 0;
    return _currentUser!.spinStreak;
  }

  /// Get time of last wheel spin for current user
  DateTime? getLastWheelSpin() {
    if (_currentUser == null) return null;
    return _lastWheelSpins[_currentUser!.id];
  }

  /// Get next available spin time (when user can spin again)
  DateTime? getNextSpinTime() {
    if (_currentUser == null) return null;

    final lastSpin = _lastWheelSpins[_currentUser!.id];
    if (lastSpin == null) return DateTime.now(); // Can spin now if never spun

    // Next spin is available 24 hours after the last spin
    return lastSpin.add(const Duration(hours: 24));
  }

  /// Get list of events the user has attended (booked)
  /// Note: This should fetch from backend EventService in production
  List<Event> getAttendedEvents() {
    // This method is kept for backward compatibility
    // In production, events should be fetched from the backend
    return [];
  }
}
