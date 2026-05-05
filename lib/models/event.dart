/// Event type enum for different booking experiences
enum EventType {
  sports, // Stadium seating with sections
  cinema, // Cinema seating with VIP sections
  festival, // Open space with VIP/Normal options
}

/// Stadium section for sports events
class StadiumSection {
  final String id;
  final String name;
  final double price;
  final int totalSeats;
  final List<bool> seatAvailability; // true = available, false = taken

  StadiumSection({
    required this.id,
    required this.name,
    required this.price,
    required this.totalSeats,
    List<bool>? seatAvailability,
  }) : seatAvailability = seatAvailability ?? List.filled(totalSeats, true);

  int get availableSeats => seatAvailability.where((s) => s).length;

  bool get isVIP {
    final text = '$id $name'.toLowerCase();
    return text.contains('vip') ||
        text.contains('premium') ||
        text.contains('exclusive') ||
        id.toUpperCase().startsWith('V');
  }
}

/// Cinema section for movie events
class CinemaSection {
  final String id;
  final String name;
  final double price;
  final int rows;
  final int seatsPerRow;
  final bool isVIP;
  final List<List<bool>> seatAvailability; // [row][seat]

  CinemaSection({
    required this.id,
    required this.name,
    required this.price,
    required this.rows,
    required this.seatsPerRow,
    required this.isVIP,
    List<List<bool>>? seatAvailability,
  }) : seatAvailability = seatAvailability ??
            List.generate(rows, (_) => List.filled(seatsPerRow, true));

  int get totalSeats => rows * seatsPerRow;
  int get availableSeats => seatAvailability.fold<int>(
      0, (sum, row) => sum + row.where((s) => s).length);
}

/// VIP Offer for festival/events without seat picking
class VIPOffer {
  final String title;
  final String description;
  final List<String> perks;

  VIPOffer({
    required this.title,
    required this.description,
    required this.perks,
  });
}

/// Event model representing a ticketed event
class Event {
  final String id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String location;
  final String? imageUrl;
  final double price;
  final String currency;
  final String category;
  final EventType eventType;
  final int totalTickets;
  final int availableTickets;
  final double rating;
  final double? userReviewRating; // Star rating from current user (1-5)
  final String? reviewVerificationCode;

  // For sports events
  final List<StadiumSection>? stadiumSections;

  // For cinema events
  final List<CinemaSection>? cinemaSections;

  // For festival events (VIP and Normal pricing)
  final double? vipPrice;

  // Optional student pricing shown in the event entry policy.
  final double? studentPrice;

  // Whether student pricing requires a student ID at entry.
  final bool requiresStudentId;

  // For festival events (VIP offer information)
  final VIPOffer? vipOffer;

  // Event scope: 'international' or 'national'
  final String eventScope;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.location,
    this.imageUrl,
    required this.price,
    this.currency = 'ALL',
    required this.category,
    required this.eventType,
    required this.totalTickets,
    required this.availableTickets,
    this.rating = 0.0,
    this.userReviewRating,
    this.reviewVerificationCode,
    this.stadiumSections,
    this.cinemaSections,
    this.vipPrice,
    this.studentPrice,
    this.requiresStudentId = false,
    this.vipOffer,
    this.eventScope = 'national',
  });

  /// Check if event has available tickets
  bool get hasAvailableTickets => availableTickets > 0;

  bool get hasVipOption {
    switch (eventType) {
      case EventType.sports:
        return stadiumSections?.any((section) => section.isVIP) ?? false;
      case EventType.cinema:
        return cinemaSections?.any((section) => section.isVIP) ?? false;
      case EventType.festival:
        return vipOffer != null || vipPrice != null;
    }
  }

  bool get hasStudentPricing => studentPrice != null;

  /// Get remaining tickets count
  int get remainingTickets => availableTickets;

  /// Check if event is in the future
  bool get isUpcoming => dateTime.isAfter(DateTime.now());

  /// Copy with method for creating modified instances
  Event copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dateTime,
    String? location,
    String? imageUrl,
    double? price,
    String? currency,
    String? category,
    EventType? eventType,
    int? totalTickets,
    int? availableTickets,
    double? rating,
    double? userReviewRating,
    String? reviewVerificationCode,
    List<StadiumSection>? stadiumSections,
    List<CinemaSection>? cinemaSections,
    double? vipPrice,
    double? studentPrice,
    bool? requiresStudentId,
    VIPOffer? vipOffer,
    String? eventScope,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      eventType: eventType ?? this.eventType,
      totalTickets: totalTickets ?? this.totalTickets,
      availableTickets: availableTickets ?? this.availableTickets,
      rating: rating ?? this.rating,
      userReviewRating: userReviewRating ?? this.userReviewRating,
      reviewVerificationCode:
          reviewVerificationCode ?? this.reviewVerificationCode,
      stadiumSections: stadiumSections ?? this.stadiumSections,
      cinemaSections: cinemaSections ?? this.cinemaSections,
      vipPrice: vipPrice ?? this.vipPrice,
      studentPrice: studentPrice ?? this.studentPrice,
      requiresStudentId: requiresStudentId ?? this.requiresStudentId,
      vipOffer: vipOffer ?? this.vipOffer,
      eventScope: eventScope ?? this.eventScope,
    );
  }
}
