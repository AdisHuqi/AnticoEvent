/// Seat selection for sports/cinema events
class SeatSelection {
  final String sectionId;
  final String sectionName;
  final String? seatNumber; // "A1", "B5" for cinema, seat number for stadium
  final double price;
  final bool isVIP;

  SeatSelection({
    required this.sectionId,
    required this.sectionName,
    this.seatNumber,
    required this.price,
    this.isVIP = false,
  });
}

/// Booking model representing a ticket booking
class Booking {
  final String id;
  final String userId;
  final String eventId;
  final String? eventTitle;
  final int ticketCount;
  final double totalPrice;
  final DateTime bookedAt;
  final BookingStatus status;
  
  // For seat-based bookings (sports/cinema events)
  final List<SeatSelection>? selectedSeats;
  
  // For festival events (VIP flag)
  final bool? isVIPTicket;

  Booking({
    required this.id,
    required this.userId,
    required this.eventId,
    this.eventTitle,
    required this.ticketCount,
    required this.totalPrice,
    required this.bookedAt,
    this.status = BookingStatus.confirmed,
    this.selectedSeats,
    this.isVIPTicket,
  });

  /// Get booking summary
  String get summary {
    if (selectedSeats != null && selectedSeats!.isNotEmpty) {
      return '${selectedSeats!.length} seats in ${selectedSeats!.first.sectionName}';
    }
    if (isVIPTicket != null) {
      return '${isVIPTicket! ? 'VIP ' : ''}Ticket x$ticketCount';
    }
    return '$ticketCount tickets';
  }

  /// Copy with method
  Booking copyWith({
    String? id,
    String? userId,
    String? eventId,
    String? eventTitle,
    int? ticketCount,
    double? totalPrice,
    DateTime? bookedAt,
    BookingStatus? status,
    List<SeatSelection>? selectedSeats,
    bool? isVIPTicket,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      ticketCount: ticketCount ?? this.ticketCount,
      totalPrice: totalPrice ?? this.totalPrice,
      bookedAt: bookedAt ?? this.bookedAt,
      status: status ?? this.status,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      isVIPTicket: isVIPTicket ?? this.isVIPTicket,
    );
  }
}

/// Enum for booking status
enum BookingStatus {
  confirmed,
  cancelled,
  completed,
  pending,
}
