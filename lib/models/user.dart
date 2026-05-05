/// User model representing a registered or guest user
class User {
  final String id;
  final String email;
  final String? username;
  final String? phone;
  final String password;
  final DateTime registeredAt;
  final bool isGuest;
  final String? profilePictureUrl;
  final int coins;
  final int spinStreak;
  final DateTime? lastSpinDate;
  final double
      activeDiscountPercent; // Active discount percentage (e.g., 10.0 for 10%)
  final DateTime? discountExpiresAt; // When the active discount expires
  final String role;

  User({
    required this.id,
    required this.email,
    this.username,
    this.phone,
    required this.password,
    required this.registeredAt,
    this.isGuest = false,
    this.profilePictureUrl,
    this.coins = 0,
    this.spinStreak = 0,
    this.lastSpinDate,
    this.activeDiscountPercent = 0.0,
    this.discountExpiresAt,
    this.role = 'user',
  });

  /// Create a guest user with minimal data
  factory User.guest() {
    return User(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      email: 'guest@anticoplatform.com',
      password: '',
      registeredAt: DateTime.now(),
      isGuest: true,
      role: 'guest',
      coins: 0,
      spinStreak: 0,
      lastSpinDate: null,
      activeDiscountPercent: 0.0,
      discountExpiresAt: null,
    );
  }

  /// Copy with method for creating modified instances
  User copyWith({
    String? id,
    String? email,
    String? username,
    String? phone,
    String? password,
    DateTime? registeredAt,
    bool? isGuest,
    String? profilePictureUrl,
    int? coins,
    int? spinStreak,
    DateTime? lastSpinDate,
    double? activeDiscountPercent,
    DateTime? discountExpiresAt,
    String? role,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      registeredAt: registeredAt ?? this.registeredAt,
      isGuest: isGuest ?? this.isGuest,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      coins: coins ?? this.coins,
      spinStreak: spinStreak ?? this.spinStreak,
      lastSpinDate: lastSpinDate ?? this.lastSpinDate,
      activeDiscountPercent:
          activeDiscountPercent ?? this.activeDiscountPercent,
      discountExpiresAt: discountExpiresAt ?? this.discountExpiresAt,
      role: role ?? this.role,
    );
  }

  bool get isAdmin => role == 'admin';
}
