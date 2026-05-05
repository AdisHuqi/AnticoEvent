/// Bid model representing a single bid on an auction item
class Bid {
  final String bidderId;
  final String bidderName;
  final String? bidderCountryCode; // For flag display
  final double amount;
  final DateTime timestamp;

  Bid({
    required this.bidderId,
    required this.bidderName,
    this.bidderCountryCode,
    required this.amount,
    required this.timestamp,
  });

  /// Copy with method for creating modified instances
  Bid copyWith({
    String? bidderId,
    String? bidderName,
    String? bidderCountryCode,
    double? amount,
    DateTime? timestamp,
  }) {
    return Bid(
      bidderId: bidderId ?? this.bidderId,
      bidderName: bidderName ?? this.bidderName,
      bidderCountryCode: bidderCountryCode ?? this.bidderCountryCode,
      amount: amount ?? this.amount,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

/// Auction model representing a rare item auction
class Auction {
  final String id;
  final String? productId;
  final String productName;
  final String description;
  final String? imageUrl;
  final double startingPrice;
  final double? currentBid;
  final DateTime closingTime;
  final List<Bid> bidHistory;
  final String category;
  final bool isRare;

  Auction({
    required this.id,
    this.productId,
    required this.productName,
    required this.description,
    this.imageUrl,
    required this.startingPrice,
    this.currentBid,
    required this.closingTime,
    this.bidHistory = const [],
    required this.category,
    this.isRare = true,
  });

  /// Get the current highest bid (or starting price if no bids)
  double get highestBid => currentBid ?? startingPrice;

  /// Get the minimum next bid
  double get nextMinimumBid {
    final highest = highestBid;
    // Increase by 10% or minimum 100 LEK
    final increase = (highest * 0.1).clamp(100.0, double.infinity);
    return highest + increase;
  }

  /// Check if auction is still active
  bool get isActive => DateTime.now().isBefore(closingTime);

  /// Get time remaining as formatted string
  String get timeRemaining {
    final now = DateTime.now();
    if (!isActive) return 'Closed';

    final duration = closingTime.difference(now);
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else {
      return '${duration.inMinutes}m remaining';
    }
  }

  /// Place a new bid
  Auction placeBid(Bid newBid) {
    if (!isActive) {
      throw Exception('Auction is closed');
    }
    if (newBid.amount < nextMinimumBid) {
      throw Exception('Bid must be at least ${nextMinimumBid}');
    }

    final updatedHistory = [...bidHistory, newBid];
    return copyWith(
      currentBid: newBid.amount,
      bidHistory: updatedHistory,
    );
  }

  /// Copy with method for creating modified instances
  Auction copyWith({
    String? id,
    String? productId,
    String? productName,
    String? description,
    String? imageUrl,
    double? startingPrice,
    double? currentBid,
    DateTime? closingTime,
    List<Bid>? bidHistory,
    String? category,
    bool? isRare,
  }) {
    return Auction(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      startingPrice: startingPrice ?? this.startingPrice,
      currentBid: currentBid ?? this.currentBid,
      closingTime: closingTime ?? this.closingTime,
      bidHistory: bidHistory ?? this.bidHistory,
      category: category ?? this.category,
      isRare: isRare ?? this.isRare,
    );
  }
}
