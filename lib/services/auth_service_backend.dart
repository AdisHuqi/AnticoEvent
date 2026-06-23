import 'dart:convert';
import 'package:anticoplatform/models/user.dart';
import 'package:anticoplatform/models/booking.dart';
import 'package:anticoplatform/models/reward.dart';
import 'package:anticoplatform/models/event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'payment_service_backend.dart';
import 'reward_service_backend.dart';

/// Authentication Service - Connects to backend
class AuthServiceBackend {
  static final AuthServiceBackend _instance = AuthServiceBackend._internal();

  User? _currentUser;
  String? _authToken;

  AuthServiceBackend._internal();

  factory AuthServiceBackend() {
    return _instance;
  }

  User? get currentUser => _currentUser;
  String? get authToken => _authToken;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'admin';

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }

  static DateTime? _toNullableDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static double _normalizeActiveDiscountPercent(
    dynamic discountPercent,
    dynamic discountExpiresAt,
  ) {
    final parsedDiscount = _toDouble(discountPercent);
    if (parsedDiscount <= 0) {
      return 0.0;
    }

    final expiry = _toNullableDateTime(discountExpiresAt);
    if (expiry != null && expiry.isBefore(DateTime.now())) {
      return 0.0;
    }

    return parsedDiscount;
  }

  static DateTime? _normalizeDiscountExpiry(
    dynamic discountPercent,
    dynamic discountExpiresAt,
  ) {
    final parsedDiscount = _toDouble(discountPercent);
    if (parsedDiscount <= 0) {
      return null;
    }

    final expiry = _toNullableDateTime(discountExpiresAt);
    if (expiry != null && expiry.isBefore(DateTime.now())) {
      return null;
    }

    return expiry;
  }

  static const String guestRestrictionMessage =
      'You must create an account or log in to perform this action.';

  static BookingStatus _parseBookingStatus(dynamic value) {
    final status = value?.toString().toLowerCase().trim();
    switch (status) {
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'completed':
        return BookingStatus.completed;
      case 'pending':
        return BookingStatus.pending;
      case 'confirmed':
      default:
        return BookingStatus.confirmed;
    }
  }

  static String _normalizeSection(String? value) =>
      (value ?? '').toLowerCase().replaceAll(RegExp(r'\s+'), '');

  static int? _parseSeatIndex(String? seatLabel) {
    if (seatLabel == null || seatLabel.isEmpty) return null;
    final match = RegExp(r'(\d+)').firstMatch(seatLabel);
    if (match == null) return null;
    final parsed = int.tryParse(match.group(1)!);
    if (parsed == null || parsed <= 0) return null;
    return parsed - 1;
  }

  static List<int>? _parseRowSeatCoordinates(String? seatLabel) {
    if (seatLabel == null || seatLabel.isEmpty) return null;
    final rowMatch =
        RegExp(r'row\s+([a-z])', caseSensitive: false).firstMatch(seatLabel);
    final seatMatch =
        RegExp(r'seat\s+(\d+)', caseSensitive: false).firstMatch(seatLabel);
    if (rowMatch == null || seatMatch == null) return null;
    final rowLetter = rowMatch.group(1);
    final seatNumber = int.tryParse(seatMatch.group(1)!);
    if (rowLetter == null || seatNumber == null || seatNumber <= 0) {
      return null;
    }
    final rowNumber = rowLetter.toUpperCase().codeUnitAt(0) - 64;
    if (rowNumber <= 0) return null;
    return [rowNumber, seatNumber];
  }

  static List<int> _extractSeatIds(dynamic rawSeatIds) {
    if (rawSeatIds is List) {
      return rawSeatIds
          .map((seat) => _toInt(seat))
          .where((seat) => seat != 0)
          .toList();
    }
    if (rawSeatIds is String) {
      try {
        final parsed = jsonDecode(rawSeatIds);
        if (parsed is List) {
          return parsed
              .map((seat) => _toInt(seat))
              .where((seat) => seat != 0)
              .toList();
        }
      } catch (_) {
        return const [];
      }
    }
    return const [];
  }

  static String _sectionDisplayName(String sectionCode) {
    final normalized = sectionCode.trim().toUpperCase();
    if (normalized.startsWith('E')) {
      return 'East Stand - $sectionCode';
    }
    if (normalized.startsWith('N')) {
      return 'North Stand - $sectionCode';
    }
    if (normalized.startsWith('S')) {
      return 'South Stand - $sectionCode';
    }
    if (normalized.startsWith('W')) {
      return 'West Stand - $sectionCode';
    }
    return sectionCode;
  }

  static String? _buildSeatLabel(Map<String, dynamic> seat) {
    final rowNumber = _toInt(seat['row_number']);
    final colNumber = _toInt(seat['col_number']);
    if (rowNumber > 1 && colNumber > 0) {
      final rowLetter = String.fromCharCode(64 + rowNumber);
      return 'Row $rowLetter Seat $colNumber';
    }
    if (colNumber > 0) {
      return 'Seat $colNumber';
    }
    final rawSeatNumber = seat['seat_number']?.toString().trim();
    return rawSeatNumber != null && rawSeatNumber.isNotEmpty
        ? rawSeatNumber
        : null;
  }

  static List<SeatSelection> _buildSelectedSeatsFromReservation({
    required List<int> seatIds,
    required Map<int, Map<String, dynamic>> seatMap,
  }) {
    final selectedSeats = <SeatSelection>[];

    for (final seatId in seatIds) {
      final seat = seatMap[seatId];
      if (seat == null) continue;
      final sectionCode = seat['section']?.toString().trim() ?? 'General';
      selectedSeats.add(
        SeatSelection(
          sectionId: sectionCode,
          sectionName: _sectionDisplayName(sectionCode),
          seatNumber: _buildSeatLabel(seat),
          price: _toDouble(seat['price']),
          isVIP: sectionCode.toLowerCase().contains('vip'),
        ),
      );
    }

    return selectedSeats;
  }

  static List<int> _buildFallbackSeatIds(
    int count, {
    Set<int>? avoid,
  }) {
    if (count <= 0) {
      return const [];
    }

    final reservedIds = avoid ?? <int>{};
    final generated = <int>[];
    var candidate = -1;

    while (generated.length < count) {
      if (!reservedIds.contains(candidate)) {
        generated.add(candidate);
      }
      candidate--;
    }

    return generated;
  }

  Future<List<int>> _mapSelectedSeatsToBackendSeatIds({
    required String eventId,
    required List<SeatSelection> selectedSeats,
  }) async {
    if (selectedSeats.isEmpty) {
      return const [];
    }

    try {
      final response = await ApiClient.get('/events/$eventId/seats');
      final rawSeats =
          response is Map<String, dynamic> ? response['seats'] : null;
      if (rawSeats is! List || rawSeats.isEmpty) {
        return const [];
      }

      final groupedSeats = <String, List<Map<String, dynamic>>>{};
      for (final rawSeat in rawSeats) {
        if (rawSeat is! Map) continue;
        final seat = Map<String, dynamic>.from(rawSeat);
        final sectionKey = _normalizeSection(seat['section']?.toString());
        groupedSeats
            .putIfAbsent(sectionKey, () => <Map<String, dynamic>>[])
            .add(seat);
      }

      for (final entry in groupedSeats.entries) {
        entry.value.sort((a, b) {
          final rowCompare =
              _toInt(a['row_number']).compareTo(_toInt(b['row_number']));
          if (rowCompare != 0) {
            return rowCompare;
          }
          final colCompare =
              _toInt(a['col_number']).compareTo(_toInt(b['col_number']));
          if (colCompare != 0) {
            return colCompare;
          }
          return _toInt(a['id']).compareTo(_toInt(b['id']));
        });
      }

      final mappedSeatIds = <int>[];

      for (final selectedSeat in selectedSeats) {
        final sectionKeys = <String>{
          _normalizeSection(selectedSeat.sectionId),
          _normalizeSection(selectedSeat.sectionName),
        }..removeWhere((key) => key.isEmpty);

        List<Map<String, dynamic>> candidates = const [];
        for (final key in sectionKeys) {
          final found = groupedSeats[key];
          if (found != null && found.isNotEmpty) {
            candidates = found;
            break;
          }
        }

        if (candidates.isEmpty) {
          continue;
        }

        int backendSeatId = 0;
        final rowSeat = _parseRowSeatCoordinates(selectedSeat.seatNumber);
        if (rowSeat != null) {
          final rowNumber = rowSeat[0];
          final seatNumber = rowSeat[1];
          final matched = candidates.firstWhere(
            (candidate) =>
                _toInt(candidate['row_number']) == rowNumber &&
                _toInt(candidate['col_number']) == seatNumber,
            orElse: () => <String, dynamic>{},
          );
          backendSeatId = _toInt(matched['id']);
        }

        if (backendSeatId <= 0) {
          final seatIndex = _parseSeatIndex(selectedSeat.seatNumber);
          if (seatIndex != null &&
              seatIndex >= 0 &&
              seatIndex < candidates.length) {
            backendSeatId = _toInt(candidates[seatIndex]['id']);
          }
        }

        if (backendSeatId > 0) {
          mappedSeatIds.add(backendSeatId);
        }
      }

      return mappedSeatIds.toSet().toList();
    } catch (_) {
      return const [];
    }
  }

  /// User Signup
  Future<User?> registerUser({
    required String email,
    required String username,
    required String phone,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await ApiClient.post(
        '/auth/user/signup',
        body: {
          'email': email,
          'username': username,
          'phone': phone,
          'password': password,
          'full_name': fullName,
        },
      );

      if (response['message'] != null) {
        // Clear guest user ID when creating a real account
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('guest_user_id');

        return User(
          id: username,
          email: email,
          username: username,
          phone: phone,
          password: password,
          registeredAt: DateTime.now(),
          coins: 0,
          activeDiscountPercent: 0.0,
          discountExpiresAt: null,
          role: 'user',
        );
      }
      return null;
    } catch (e) {
      throw Exception('Signup failed: $e');
    }
  }

  /// User Login
  Future<bool> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final loginPayload = <String, dynamic>{
        'password': password,
      };
      if (email.contains('@')) {
        loginPayload['email'] = email;
      } else {
        loginPayload['username'] = email;
      }

      final response = await ApiClient.post(
        '/auth/user/login',
        body: loginPayload,
      );

      if (response['token'] != null && response['user'] != null) {
        // Clear guest user ID when logging in with real account
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('guest_user_id');

        _authToken = response['token'];
        ApiClient.setToken(_authToken!);

        final userData = response['user'];
        _currentUser = User(
          id: userData['id'].toString(),
          email: userData['email'],
          username: userData['username'],
          phone: userData['phone'] ?? '',
          password: password,
          registeredAt: DateTime.now(),
          profilePictureUrl: userData['profile_picture'] ?? '',
          coins: _toInt(userData['coins']),
          activeDiscountPercent: _normalizeActiveDiscountPercent(
            userData['active_discount_percent'],
            userData['discount_expires_at'],
          ),
          discountExpiresAt: _normalizeDiscountExpiry(
            userData['active_discount_percent'],
            userData['discount_expires_at'],
          ),
          role: userData['role']?.toString() ?? 'user',
        );

        return true;
      }
      return false;
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  /// Admin Login
  Future<bool> adminLogin({
    required String email,
    required String password,
  }) async {
    try {
      final loginPayload = <String, dynamic>{
        'password': password,
      };
      if (email.contains('@')) {
        loginPayload['email'] = email;
      } else {
        loginPayload['username'] = email;
      }

      final response = await ApiClient.post(
        '/auth/admin/login',
        body: loginPayload,
      );

      if (response['token'] != null && response['admin'] != null) {
        _authToken = response['token'];
        ApiClient.setToken(_authToken!);

        final adminData = response['admin'];
        _currentUser = User(
          id: adminData['id'].toString(),
          email: adminData['email'],
          username: adminData['username'],
          phone: '',
          password: password,
          registeredAt: DateTime.now(),
          coins: 0,
          activeDiscountPercent: 0.0,
          discountExpiresAt: null,
          role: 'admin',
        );

        return true;
      }
      return false;
    } catch (e) {
      throw Exception('Admin login failed: $e');
    }
  }

  /// Get User Profile
  Future<User?> getUserProfile(String userId) async {
    try {
      final response = await ApiClient.get('/users/$userId');

      if (response['user'] != null) {
        final userData = response['user'];
        return User(
          id: userData['id'].toString(),
          email: userData['email'],
          username: userData['username'],
          phone: userData['phone'] ?? '',
          password: '',
          registeredAt: DateTime.now(),
          profilePictureUrl: userData['profile_picture'] ?? '',
          coins: _toInt(userData['coins']),
          activeDiscountPercent: _normalizeActiveDiscountPercent(
            userData['active_discount_percent'],
            userData['discount_expires_at'],
          ),
          discountExpiresAt: _normalizeDiscountExpiry(
            userData['active_discount_percent'],
            userData['discount_expires_at'],
          ),
          role: userData['role']?.toString() ?? 'user',
        );
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch profile: $e');
    }
  }

  /// Update User Profile
  Future<bool> updateUserProfile({
    required String userId,
    required String fullName,
    required String phone,
    String? profilePicture,
  }) async {
    try {
      final response = await ApiClient.put(
        '/users/$userId',
        body: {
          'full_name': fullName,
          'phone': phone,
          'profile_picture': profilePicture,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Profile update failed: $e');
    }
  }

  /// Admin update user
  Future<bool> updateUserAdmin({
    required String userId,
    required String username,
    required String email,
    required String fullName,
    required String phone,
    required int coins,
    String? profilePicture,
  }) async {
    try {
      final response = await ApiClient.put(
        '/users/$userId/admin',
        body: {
          'username': username,
          'email': email,
          'full_name': fullName,
          'phone': phone,
          'profile_picture': profilePicture,
          'coins': coins,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Admin user update failed: $e');
    }
  }

  /// Admin delete user
  Future<bool> deleteUserAdmin(String userId) async {
    try {
      final response = await ApiClient.delete('/users/$userId/admin');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Admin user delete failed: $e');
    }
  }

  /// Get User Coins
  Future<int> getUserCoins(String userId) async {
    try {
      final response = await ApiClient.get('/users/$userId/coins');
      return response['coins'] ?? 0;
    } catch (e) {
      throw Exception('Failed to fetch coins: $e');
    }
  }

  /// Add Coins
  Future<bool> addCoins({
    required String userId,
    required int amount,
    String? description,
  }) async {
    try {
      final response = await ApiClient.post(
        '/users/$userId/coins/add',
        body: {
          'amount': amount,
          'description': description ?? 'Manual coin addition',
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to add coins: $e');
    }
  }

  /// Logout
  void logout() async {
    _currentUser = null;
    _authToken = null;
    ApiClient.clearToken();

    // Clear guest user ID if logging out from guest account
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('guest_user_id');
  }

  /// Get all users (Admin only)
  Future<List<User>> getAllUsers() async {
    try {
      final response = await ApiClient.get('/users');

      final rawUsers = response['users'];
      if (rawUsers is List) {
        return rawUsers
            .whereType<Map<String, dynamic>>()
            .map(_userFromJson)
            .toList();
      }
      return [];
    } catch (e) {
      // Return empty list instead of throwing for missing endpoint
      print('Warning: Could not fetch users: $e');
      return [];
    }
  }

  /// Check if current user is a guest
  bool get isGuest => _currentUser?.isGuest ?? false;

  // ===== Booking Methods =====

  /// Book tickets for an event
  /// Returns booking if successful, null otherwise
  Future<Booking?> bookTickets({
    required String eventId,
    String? eventTitle,
    required int ticketCount,
    required double totalPrice,
    List<SeatSelection>? selectedSeats,
    bool? isVIPTicket,
  }) async {
    if (_currentUser == null || isGuest) {
      throw Exception(guestRestrictionMessage);
    }

    try {
      final alreadyBooked = await getTicketsBookedForEvent(eventId);
      if (alreadyBooked + ticketCount > 5) {
        throw Exception('You can book a maximum of 5 tickets per event');
      }

      List<int> seatIds = [];
      if (selectedSeats != null && selectedSeats.isNotEmpty) {
        seatIds = await _mapSelectedSeatsToBackendSeatIds(
          eventId: eventId,
          selectedSeats: selectedSeats,
        );
      }

      if (seatIds.length < ticketCount) {
        final fallbackIds = _buildFallbackSeatIds(
          ticketCount - seatIds.length,
          avoid: seatIds.toSet(),
        );
        seatIds = [...seatIds, ...fallbackIds];
      }

      if (seatIds.length > ticketCount) {
        seatIds = seatIds.take(ticketCount).toList();
      }

      final requestBody = {
        'event_id': eventId,
        'seat_ids': seatIds,
        'total_price': totalPrice,
      };

      final response = await ApiClient.post(
        '/reservations',
        body: requestBody,
      );

      if (response is Map<String, dynamic> &&
          response['reservationId'] != null) {
        return Booking(
          id: response['reservationId'].toString(),
          userId: _currentUser!.id,
          eventId: eventId,
          eventTitle: eventTitle,
          ticketCount: ticketCount,
          totalPrice: totalPrice,
          bookedAt: DateTime.now(),
          selectedSeats: selectedSeats,
          isVIPTicket: isVIPTicket,
        );
      }

      final backendMessage = response is Map<String, dynamic>
          ? response['message']?.toString()
          : null;
      throw Exception(backendMessage ?? 'Booking failed');
    } catch (e) {
      throw Exception('Booking failed: $e');
    }
  }

  Future<void> startStripeTicketCheckout({
    required String eventId,
    required String eventTitle,
    required int ticketCount,
    required double totalPrice,
    List<SeatSelection>? selectedSeats,
  }) async {
    if (_currentUser == null || isGuest) {
      throw Exception(guestRestrictionMessage);
    }

    final alreadyBooked = await getTicketsBookedForEvent(eventId);
    if (alreadyBooked + ticketCount > 5) {
      throw Exception('You can book a maximum of 5 tickets per event');
    }

    List<int> seatIds = [];
    if (selectedSeats != null && selectedSeats.isNotEmpty) {
      seatIds = await _mapSelectedSeatsToBackendSeatIds(
        eventId: eventId,
        selectedSeats: selectedSeats,
      );
    }

    if (seatIds.length < ticketCount) {
      final fallbackIds = _buildFallbackSeatIds(
        ticketCount - seatIds.length,
        avoid: seatIds.toSet(),
      );
      seatIds = [...seatIds, ...fallbackIds];
    }

    if (seatIds.length > ticketCount) {
      seatIds = seatIds.take(ticketCount).toList();
    }

    await PaymentServiceBackend.startStripeCheckout(
      type: 'event',
      title: eventTitle,
      amount: totalPrice,
      reservation: {
        'event_id': eventId,
        'seat_ids': seatIds,
        'total_price': totalPrice,
      },
    );
  }

  /// Get all bookings for current user
  Future<List<Booking>> getUserBookings() async {
    if (_currentUser == null) return [];

    try {
      final response =
          await ApiClient.get('/reservations/user/${_currentUser!.id}');
      final reservationsList = response is Map<String, dynamic>
          ? (response['reservations'] as List<dynamic>? ?? const [])
          : (response is List ? response : const []);
      final seatCache = <String, Map<int, Map<String, dynamic>>>{};
      final bookings = <Booking>[];

      for (final rawReservation in reservationsList.whereType<Map>()) {
        final reservation = Map<String, dynamic>.from(rawReservation);
        final seatIds = _extractSeatIds(reservation['seat_ids']);
        final eventId = reservation['event_id']?.toString() ?? '';
        final fallbackTicketCount = _toInt(reservation['ticket_count']);
        final ticketCount = seatIds.isNotEmpty
            ? seatIds.length
            : (fallbackTicketCount > 0 ? fallbackTicketCount : 1);
        List<SeatSelection>? selectedSeats;

        if (seatIds.isNotEmpty && eventId.isNotEmpty) {
          if (!seatCache.containsKey(eventId)) {
            try {
              final seatResponse =
                  await ApiClient.get('/events/$eventId/seats');
              final rawSeats = seatResponse is Map<String, dynamic>
                  ? seatResponse['seats']
                  : null;
              final mappedSeats = <int, Map<String, dynamic>>{};
              if (rawSeats is List) {
                for (final rawSeat in rawSeats.whereType<Map>()) {
                  final seat = Map<String, dynamic>.from(rawSeat);
                  final seatId = _toInt(seat['id']);
                  if (seatId > 0) {
                    mappedSeats[seatId] = seat;
                  }
                }
              }
              seatCache[eventId] = mappedSeats;
            } catch (_) {
              seatCache[eventId] = <int, Map<String, dynamic>>{};
            }
          }

          selectedSeats = _buildSelectedSeatsFromReservation(
            seatIds: seatIds,
            seatMap: seatCache[eventId] ?? const {},
          );
          if (selectedSeats.isEmpty) {
            selectedSeats = null;
          }
        }

        bookings.add(
          Booking(
            id: reservation['id']?.toString() ?? '',
            userId: _currentUser!.id,
            eventId: eventId,
            eventTitle: reservation['event_title']?.toString() ??
                reservation['title']?.toString(),
            ticketCount: ticketCount,
            totalPrice: _toDouble(reservation['total_price']),
            bookedAt: _toDateTime(
              reservation['created_at'] ?? reservation['reservation_date'],
            ),
            status: _parseBookingStatus(reservation['status']),
            selectedSeats: selectedSeats,
            isVIPTicket: false,
          ),
        );
      }

      return bookings;
    } catch (e) {
      print('Error fetching reservations: $e');
      return [];
    }
  }

  Future<bool> confirmAttendance(String reservationId) async {
    if (_currentUser == null || isGuest) {
      throw Exception(guestRestrictionMessage);
    }

    try {
      final response = await ApiClient.post(
        '/reservations/$reservationId/confirm-attendance',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to confirm attendance: $e');
    }
  }

  /// Get total tickets booked for specific event by current user
  Future<int> getTicketsBookedForEvent(String eventId) async {
    if (_currentUser == null) return 0;

    try {
      final bookings = await getUserBookings();
      return bookings
          .where((b) => b.eventId == eventId)
          .fold<int>(0, (sum, b) => sum + b.ticketCount);
    } catch (e) {
      return 0;
    }
  }

  // ===== Reward Methods =====

  /// Add a reward to current user
  Future<bool> addReward(Reward reward) async {
    if (_currentUser == null) return false;

    try {
      final response = await ApiClient.post(
        '/rewards/add',
        body: {
          'name': reward.name,
          'description': reward.description,
          'type': reward.type.toString(),
          'value': reward.value,
          'expires_at': reward.expiresAt?.toIso8601String(),
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to add reward: $e');
    }
  }

  /// Get all rewards for current user (both wheel spins and redeemed shop rewards)
  Future<List<Reward>> getUserRewards() async {
    if (_currentUser == null) return [];

    try {
      List<Reward> allRewards = [];

      // Fetch wheel spin rewards
      try {
        final response =
            await ApiClient.get('/wheel/rewards/${_currentUser!.id}');
        if (response['rewards'] != null && response['rewards'] is List) {
          final wheelRewards = (response['rewards'] as List)
              .map((r) => Reward(
                    id: r['id'].toString(),
                    name: r['name'] ?? r['title'] ?? '',
                    description: r['description'] ?? '',
                    type: _parseRewardType(
                      r['type'],
                      name: r['name'] ?? r['title'],
                      description: r['description'],
                      discountPercent: r['value'],
                      productId: r['product_id']?.toString(),
                    ),
                    value: _toDouble(r['value']),
                    expiresAt: r['expires_at'] != null
                        ? DateTime.parse(r['expires_at'])
                        : null,
                    origin: RewardOrigin.wheel,
                    productId: r['product_id']?.toString(),
                    catalogRewardId: r['reward_id']?.toString(),
                  ))
              .toList();
          allRewards.addAll(wheelRewards);
        }
      } catch (e) {
        print('Error fetching wheel rewards: $e');
        // Continue even if wheel rewards fail
      }

      // Fetch redeemed coin shop rewards
      try {
        final rewardsList =
            await RewardServiceBackend.getUserRewards(_currentUser!.id);
        final shopRewards = rewardsList
            .map((r) => Reward(
                  id: (r['user_reward_id'] ??
                          r['id'] ??
                          r['reward_id'] ??
                          r['rewardId'] ??
                          r['catalog_reward_id'])
                      .toString(),
                  name: r['title'] ?? r['name'] ?? '',
                  description: r['description'] ?? '',
                  type: _parseRewardType(
                    r['type'],
                    name: r['title'] ?? r['name'],
                    description: r['description'],
                    discountPercent: r['discount_percent'],
                    productId: r['product_id']?.toString(),
                  ),
                  value:
                      _toDouble(r['discount_percent'] ?? r['coins_required']),
                  expiresAt: r['expires_at'] != null
                      ? DateTime.parse(r['expires_at'])
                      : null,
                  origin: RewardOrigin.shop,
                  productId: r['product_id']?.toString(),
                  catalogRewardId: (r['catalog_reward_id'] ??
                          r['reward_id'] ??
                          r['rewardId'])
                      ?.toString(),
                ))
            .toList();
        allRewards.addAll(shopRewards);
      } catch (e) {
        print('Error fetching shop rewards: $e');
      }

      return allRewards;
    } catch (e) {
      print('Error fetching user rewards: $e');
      return [];
    }
  }

  /// Parse reward type from backend data
  RewardType _parseRewardType(
    dynamic typeData, {
    String? name,
    String? description,
    dynamic discountPercent,
    String? productId,
  }) {
    final rewardText = '${name ?? ''} ${description ?? ''}'.toLowerCase();

    if (typeData is String) {
      final normalized = typeData.toLowerCase().trim();
      switch (normalized) {
        case 'discount':
          return RewardType.discount;
        case 'voucher':
          return RewardType.voucher;
        case 'free_ticket':
        case 'freeticket':
          return RewardType.freeTicket;
        case 'vip_pass':
        case 'vippass':
          return RewardType.vipPass;
        case 'noreward':
        case 'no_reward':
        case 'try again tomorrow':
        case 'try again':
          return RewardType.noReward;
        default:
          if (normalized.contains('try again') ||
              normalized.contains('no reward')) {
            return RewardType.noReward;
          }
          if (normalized.contains('free') &&
              (normalized.contains('ticket') || normalized.contains('seat'))) {
            return RewardType.freeTicket;
          }
          if (normalized.contains('vip')) {
            return RewardType.vipPass;
          }
          if (normalized.contains('discount') ||
              normalized.contains('coupon') ||
              normalized.contains('%')) {
            return RewardType.discount;
          }
          if (normalized.contains('voucher') ||
              normalized.contains('ticket') ||
              normalized.contains('event') ||
              normalized.contains('festival') ||
              normalized.contains('cinema') ||
              normalized.contains('movie') ||
              normalized.contains('stadium') ||
              normalized.contains('sport')) {
            return RewardType.voucher;
          }
          break;
      }
    }

    if (_toDouble(discountPercent) > 0 || (typeData is num && typeData > 0)) {
      return RewardType.discount;
    }

    if (rewardText.contains('try again') || rewardText.contains('no reward')) {
      return RewardType.noReward;
    }

    if (rewardText.contains('free') &&
        (rewardText.contains('ticket') || rewardText.contains('seat'))) {
      return RewardType.freeTicket;
    }

    if (rewardText.contains('vip')) {
      return RewardType.vipPass;
    }

    if ((productId ?? '').trim().isNotEmpty) {
      return RewardType.voucher;
    }

    if (rewardText.contains('discount') ||
        rewardText.contains('coupon') ||
        rewardText.contains('% off') ||
        rewardText.contains(' off ')) {
      return RewardType.discount;
    }

    if (rewardText.contains('voucher') ||
        rewardText.contains('ticket') ||
        rewardText.contains('event') ||
        rewardText.contains('festival') ||
        rewardText.contains('cinema') ||
        rewardText.contains('movie') ||
        rewardText.contains('stadium') ||
        rewardText.contains('sport') ||
        rewardText.contains('shop') ||
        rewardText.contains('merch') ||
        rewardText.contains('product') ||
        rewardText.contains('box')) {
      return RewardType.voucher;
    }

    return RewardType.noReward;
  }

  // ===== Wheel Spin Methods =====

  /// Check if user can spin the wheel today
  Future<bool> canSpinWheel() async {
    if (_currentUser == null) return false;

    try {
      final response =
          await ApiClient.get('/wheel/can-spin/${_currentUser!.id}');
      return response['can_spin'] ?? true; // Default to true if key missing
    } catch (e) {
      print('canSpinWheel error: $e');
      // If endpoint doesn't exist or errors, allow new users to spin
      return true;
    }
  }

  /// Record a wheel spin for the current user
  Future<bool> recordWheelSpin() async {
    if (_currentUser == null) return false;

    try {
      final response = await ApiClient.post(
        '/wheel/spin',
        body: {
          'user_id': _currentUser!.id,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to record spin: $e');
    }
  }

  /// Get current spin streak for current user
  Future<int> getSpinStreak() async {
    if (_currentUser == null) return 0;

    try {
      final response = await ApiClient.get('/wheel/streak/${_currentUser!.id}');
      return response['streak'] ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Get time of last wheel spin for current user
  Future<DateTime?> getLastWheelSpin() async {
    if (_currentUser == null) return null;

    try {
      final response =
          await ApiClient.get('/wheel/last-spin/${_currentUser!.id}');
      if (response['last_spin'] != null) {
        return DateTime.parse(response['last_spin']);
      }
      return null;
    } catch (e) {
      print('getLastWheelSpin error: $e');
      // Endpoint doesn't exist - return null to allow spinning
      return null;
    }
  }

  /// Get next available spin time (when user can spin again)
  Future<DateTime?> getNextSpinTime() async {
    if (_currentUser == null) return null;

    try {
      final response =
          await ApiClient.get('/wheel/next-spin/${_currentUser!.id}');
      if (response['next_spin'] != null) {
        return DateTime.parse(response['next_spin']);
      }
      // Endpoint doesn't exist - return null to allow spinning immediately
      return null;
    } catch (e) {
      print('getNextSpinTime error: $e');
      return null;
    }
  }

  /// Get list of events the user has attended (booked)
  Future<List<Event>> getAttendedEvents() async {
    if (_currentUser == null) return [];

    try {
      final response =
          await ApiClient.get('/events/attended/${_currentUser!.id}');

      if (response['events'] != null) {
        final eventsList = response['events'] as List;
        return eventsList.map((e) {
          final rawType = e['event_type']?.toString().toLowerCase() ?? '';
          EventType eventType = EventType.festival;
          if (rawType == 'sports' || rawType == 'sport') {
            eventType = EventType.sports;
          } else if (rawType == 'cinema' || rawType == 'movie') {
            eventType = EventType.cinema;
          }

          return Event(
            id: e['id'].toString(),
            title: e['title'] ?? '',
            description: e['description'] ?? '',
            dateTime: _toDateTime(e['date_time']),
            location: e['location'] ?? '',
            imageUrl: e['image_url'] ?? '',
            price: _toDouble(e['price']),
            category: e['category']?.toString() ??
                (rawType.isNotEmpty
                    ? rawType[0].toUpperCase() + rawType.substring(1)
                    : 'Festival'),
            eventType: eventType,
            totalTickets: _toInt(e['total_tickets']),
            availableTickets: _toInt(e['available_tickets']),
            rating: _toDouble(e['rating']),
            reviewVerificationCode: e['review_verification_code']?.toString(),
          );
        }).toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch attended events: $e');
    }
  }

  Future<int> getUserReviewCount() async {
    if (_currentUser == null || isGuest) return 0;

    try {
      final response =
          await ApiClient.get('/reviews/user/${_currentUser!.id}/count');
      return _toInt(response is Map<String, dynamic> ? response['count'] : 0);
    } catch (_) {
      return 0;
    }
  }

  Future<User?> refreshCurrentUser() async {
    if (_currentUser == null || isGuest) {
      return _currentUser;
    }

    final refreshed = await getUserProfile(_currentUser!.id);
    if (refreshed != null) {
      _currentUser = refreshed.copyWith(password: _currentUser!.password);
    }
    return _currentUser;
  }

  /// Login as guest user (if backend supports it)
  Future<bool> loginAsGuest() async {
    try {
      _currentUser = null;
      _authToken = null;
      ApiClient.clearToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('guest_user_id');

      final response = await ApiClient.post(
        '/auth/guest/login',
        body: {},
      );
      if (response['token'] != null && response['user'] != null) {
        _authToken = response['token'];
        ApiClient.setToken(_authToken!);

        final userData = response['user'];
        final userId = userData['id'].toString();

        _currentUser = User(
          id: userId,
          email: userData['email'],
          username: userData['username'],
          phone: userData['phone'] ?? '',
          password: '',
          registeredAt: DateTime.now(),
          profilePictureUrl: userData['profile_picture'],
          coins: _toInt(userData['coins']),
          activeDiscountPercent: 0.0,
          discountExpiresAt: null,
          role: userData['role']?.toString() ?? 'guest',
          isGuest: true,
        );
        return true;
      }
      return false;
    } catch (e) {
      throw Exception('Guest login failed: $e');
    }
  }

  User _userFromJson(Map<String, dynamic> data) {
    final createdAtRaw = data['created_at'] ?? data['registered_at'];
    DateTime registeredAt = DateTime.now();
    if (createdAtRaw != null) {
      registeredAt =
          DateTime.tryParse(createdAtRaw.toString()) ?? DateTime.now();
    }

    return User(
      id: data['id']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      username: data['username']?.toString(),
      phone: data['phone']?.toString(),
      password: '',
      registeredAt: registeredAt,
      profilePictureUrl: data['profile_picture']?.toString(),
      coins: _toInt(data['coins']),
      activeDiscountPercent: _normalizeActiveDiscountPercent(
        data['active_discount_percent'],
        data['discount_expires_at'],
      ),
      discountExpiresAt: _normalizeDiscountExpiry(
        data['active_discount_percent'],
        data['discount_expires_at'],
      ),
      role: data['role']?.toString() ?? 'user',
    );
  }
}
