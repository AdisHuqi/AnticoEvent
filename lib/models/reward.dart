/// Reward model representing Wheel of Fortune rewards
class Reward {
  final String id;
  final String name;
  final String description;
  final RewardType type;
  final double value; // For percentage discount or amount
  final DateTime? expiresAt;
  final RewardOrigin origin;
  final String? productId;
  final String? catalogRewardId;

  Reward({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.value,
    this.expiresAt,
    this.origin = RewardOrigin.unknown,
    this.productId,
    this.catalogRewardId,
  });

  /// Create Reward from JSON response
  factory Reward.fromJson(Map<String, dynamic> json) {
    final rawValue = json['discount_percent'] ?? json['value'] ?? 0;
    final parsedValue = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse(rawValue?.toString() ?? '') ?? 0.0;
    return Reward(
      id: json['id']?.toString() ?? '',
      name: json['title'] ?? json['name'] ?? '',
      description: json['description'] ?? '',
      type: _parseRewardType(json['type'] ?? 'voucher'),
      value: parsedValue,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      origin: _parseRewardOrigin(json['origin']),
      productId: json['product_id']?.toString(),
      catalogRewardId:
          (json['catalog_reward_id'] ?? json['reward_id'] ?? json['rewardId'])
              ?.toString(),
    );
  }

  static RewardType _parseRewardType(String typeStr) {
    switch (typeStr.toLowerCase()) {
      case 'discount':
        return RewardType.discount;
      case 'free_ticket':
      case 'freeticket':
        return RewardType.freeTicket;
      case 'voucher':
        return RewardType.voucher;
      case 'vip_pass':
      case 'vippass':
        return RewardType.vipPass;
      default:
        return RewardType.noReward;
    }
  }

  static RewardOrigin _parseRewardOrigin(dynamic value) {
    switch (value?.toString().toLowerCase().trim()) {
      case 'shop':
        return RewardOrigin.shop;
      case 'wheel':
        return RewardOrigin.wheel;
      default:
        return RewardOrigin.unknown;
    }
  }

  /// Check if reward is still valid
  bool get isValid {
    if (expiresAt == null) return true;
    return expiresAt!.isAfter(DateTime.now());
  }

  /// Copy with method
  Reward copyWith({
    String? id,
    String? name,
    String? description,
    RewardType? type,
    double? value,
    DateTime? expiresAt,
    RewardOrigin? origin,
    String? productId,
    String? catalogRewardId,
  }) {
    return Reward(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      value: value ?? this.value,
      expiresAt: expiresAt ?? this.expiresAt,
      origin: origin ?? this.origin,
      productId: productId ?? this.productId,
      catalogRewardId: catalogRewardId ?? this.catalogRewardId,
    );
  }
}

/// Enum for reward types
enum RewardType {
  discount, // 10% Discount
  freeTicket, // Free Ticket
  voucher, // Ticket voucher / offer
  vipPass, // VIP Pass
  noReward, // No Reward
}

enum RewardOrigin {
  shop,
  wheel,
  unknown,
}

/// WheelSpin model representing a single spin result
class WheelSpin {
  final String userId;
  final Reward reward;
  final DateTime spinTime;

  WheelSpin({
    required this.userId,
    required this.reward,
    required this.spinTime,
  });
}
