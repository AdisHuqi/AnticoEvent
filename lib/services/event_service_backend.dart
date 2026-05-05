import 'package:anticoplatform/models/event.dart';
import 'api_client.dart';

/// Event Service - Fetches events from backend
class EventServiceBackend {
  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    final normalized = value?.toString().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  static List<dynamic> _extractEvents(dynamic response) {
    if (response is Map && response['events'] is List) {
      return response['events'] as List<dynamic>;
    }
    if (response is List) {
      return response;
    }
    return const [];
  }

  static List<dynamic> _extractSeats(dynamic response) {
    if (response is Map && response['seats'] is List) {
      return response['seats'] as List<dynamic>;
    }
    if (response is List) {
      return response;
    }
    return const [];
  }

  static EventType _parseEventType(Map<String, dynamic> eventData) {
    final raw =
        (eventData['event_type'] ?? eventData['type'] ?? eventData['category'])
            ?.toString()
            .toLowerCase()
            .trim();
    if (raw == 'sports' || raw == 'sport' || raw == 'stadium') {
      return EventType.sports;
    }
    if (raw == 'cinema' || raw == 'movie') {
      return EventType.cinema;
    }
    return EventType.festival;
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) {
      return DateTime.now();
    }
    final parsed = DateTime.tryParse(value.toString());
    return parsed ?? DateTime.now();
  }

  static int _resolveAvailableTickets(
    Map<String, dynamic> eventData,
    int totalSeats,
  ) {
    final rawAvailable = eventData['available_seats'];
    if (rawAvailable == null) {
      return totalSeats > 0 ? totalSeats : 0;
    }

    if (rawAvailable is String && rawAvailable.trim().isEmpty) {
      return totalSeats > 0 ? totalSeats : 0;
    }

    final parsed = _toInt(rawAvailable);
    return parsed < 0 ? 0 : parsed;
  }

  static String _titleCase(String value) {
    if (value.isEmpty) return value;
    final words = value
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .map((part) {
      final lower = part.toLowerCase();
      return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }).toList();
    return words.join(' ');
  }

  static String _categoryFromEvent(
      Map<String, dynamic> eventData, EventType type) {
    final rawCategory = eventData['category']?.toString().trim();
    if (rawCategory != null && rawCategory.isNotEmpty) {
      return rawCategory;
    }
    final rawType = eventData['event_type']?.toString().trim();
    if (rawType != null && rawType.isNotEmpty) {
      return _titleCase(rawType);
    }
    switch (type) {
      case EventType.sports:
        return 'Sports';
      case EventType.cinema:
        return 'Cinema';
      case EventType.festival:
        return 'Festival';
    }
  }

  static bool _seatAvailable(dynamic value) => _toBool(value);

  static int _seatSort(Map<String, dynamic> a, Map<String, dynamic> b) {
    final rowA = _toInt(a['row_number']);
    final rowB = _toInt(b['row_number']);
    if (rowA != rowB) {
      return rowA.compareTo(rowB);
    }

    final colA = _toInt(a['col_number']);
    final colB = _toInt(b['col_number']);
    if (colA != colB) {
      return colA.compareTo(colB);
    }

    return _toInt(a['id']).compareTo(_toInt(b['id']));
  }

  static List<StadiumSection> _buildStadiumSectionsFromSeats({
    required List<dynamic> seats,
    required double fallbackPrice,
  }) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final rawSeat in seats) {
      if (rawSeat is! Map) continue;
      final seat = Map<String, dynamic>.from(rawSeat);
      final sectionName = seat['section']?.toString().trim();
      final key = (sectionName == null || sectionName.isEmpty)
          ? 'General'
          : sectionName;
      grouped.putIfAbsent(key, () => <Map<String, dynamic>>[]).add(seat);
    }

    if (grouped.isEmpty) {
      return const [];
    }

    String sectionDisplayName(String sectionCode) {
      final normalized = sectionCode.trim().toUpperCase();
      if (normalized.startsWith('E')) {
        return 'East Sections (E) - $sectionCode';
      }
      if (normalized.startsWith('N')) {
        return 'North Sections (N) - $sectionCode';
      }
      if (normalized.startsWith('S')) {
        return 'South Sections (S) - $sectionCode';
      }
      if (normalized.startsWith('W')) {
        return 'West Sections (W) - $sectionCode';
      }
      if (normalized.startsWith('V')) {
        return 'V Sections (V) - $sectionCode';
      }
      return sectionCode;
    }

    final sections = grouped.entries.map((entry) {
      final sectionSeats = entry.value..sort(_seatSort);
      final price = _toDouble(sectionSeats.first['price']);
      final resolvedPrice = price > 0 ? price : fallbackPrice;
      final sectionCode = entry.key;
      return StadiumSection(
        id: sectionCode,
        name: sectionDisplayName(sectionCode),
        price: resolvedPrice,
        totalSeats: sectionSeats.length,
        seatAvailability: sectionSeats
            .map((seat) => _seatAvailable(seat['is_available']))
            .toList(),
      );
    }).toList();

    sections.sort((a, b) {
      final priceCompare = b.price.compareTo(a.price);
      if (priceCompare != 0) return priceCompare;
      return a.name.compareTo(b.name);
    });
    return sections;
  }

  static List<CinemaSection> _buildCinemaSectionsFromSeats({
    required List<dynamic> seats,
    required double fallbackPrice,
  }) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final rawSeat in seats) {
      if (rawSeat is! Map) continue;
      final seat = Map<String, dynamic>.from(rawSeat);
      final sectionName = seat['section']?.toString().trim();
      final key = (sectionName == null || sectionName.isEmpty)
          ? 'Standard'
          : sectionName;
      grouped.putIfAbsent(key, () => <Map<String, dynamic>>[]).add(seat);
    }

    if (grouped.isEmpty) {
      return const [];
    }

    final sections = grouped.entries.map((entry) {
      final sectionSeats = entry.value;
      var maxRow = 0;
      var maxCol = 0;

      for (final seat in sectionSeats) {
        maxRow = maxRow < _toInt(seat['row_number'])
            ? _toInt(seat['row_number'])
            : maxRow;
        maxCol = maxCol < _toInt(seat['col_number'])
            ? _toInt(seat['col_number'])
            : maxCol;
      }

      final rows = maxRow > 0 ? maxRow : 1;
      final seatsPerRow =
          maxCol > 0 ? maxCol : sectionSeats.length.clamp(1, 30).toInt();
      final seatAvailability =
          List.generate(rows, (_) => List<bool>.filled(seatsPerRow, false));

      for (final seat in sectionSeats) {
        final rowIndex = _toInt(seat['row_number']) - 1;
        final seatIndex = _toInt(seat['col_number']) - 1;
        if (rowIndex < 0 ||
            rowIndex >= rows ||
            seatIndex < 0 ||
            seatIndex >= seatsPerRow) {
          continue;
        }
        seatAvailability[rowIndex][seatIndex] =
            _seatAvailable(seat['is_available']);
      }

      final price = _toDouble(sectionSeats.first['price']);
      final lowerName = entry.key.toLowerCase();

      return CinemaSection(
        id: entry.key,
        name: entry.key,
        price: price > 0 ? price : fallbackPrice,
        rows: rows,
        seatsPerRow: seatsPerRow,
        isVIP: lowerName.contains('vip') || lowerName.contains('premium'),
        seatAvailability: seatAvailability,
      );
    }).toList();

    sections.sort((a, b) => a.name.compareTo(b.name));
    return sections;
  }

  /// Get all events
  static Future<List<Event>> getAllEvents() async {
    try {
      final response = await ApiClient.get('/events');
      final eventsData = _extractEvents(response);
      if (eventsData.isEmpty) {
        return [];
      }

      final parsedEvents = await Future.wait(
        eventsData.map((rawEvent) async {
          if (rawEvent is! Map) {
            return null;
          }

          final eventData = Map<String, dynamic>.from(rawEvent);
          final eventType = _parseEventType(eventData);
          List<dynamic> seats = const [];

          if (eventType != EventType.festival && eventData['id'] != null) {
            try {
              final seatsResponse =
                  await ApiClient.get('/events/${eventData['id']}/seats');
              seats = _extractSeats(seatsResponse);
            } catch (_) {
              seats = const [];
            }
          }

          return _parseEventWithSeats(eventData, seats: seats);
        }),
      );

      return parsedEvents.whereType<Event>().toList();
    } catch (e) {
      print('Warning: Could not fetch events: $e');
      return [];
    }
  }

  /// Get event by ID
  static Future<Event?> getEventById(String eventId) async {
    try {
      final response = await ApiClient.get('/events/$eventId');
      if (response is Map &&
          response['event'] != null &&
          response['event'] is Map) {
        final eventData = Map<String, dynamic>.from(response['event']);
        final eventType = _parseEventType(eventData);
        List<dynamic> seats = const [];
        if (eventType != EventType.festival) {
          try {
            final seatsResponse = await ApiClient.get('/events/$eventId/seats');
            seats = _extractSeats(seatsResponse);
          } catch (_) {
            seats = const [];
          }
        }
        return _parseEventWithSeats(eventData, seats: seats);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch event: $e');
    }
  }

  /// Get event seats
  static Future<List<dynamic>> getEventSeats(String eventId) async {
    try {
      final response = await ApiClient.get('/events/$eventId/seats');

      if (response['seats'] != null) {
        return response['seats'];
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch seats: $e');
    }
  }

  /// Create event (Admin only)
  static Future<bool> createEvent({
    required String title,
    required String description,
    required String eventType,
    required DateTime startDate,
    required DateTime endDate,
    required String location,
    required int totalSeats,
    required double pricePerSeat,
    required String currency,
    String? imageUrl,
    double? vipPrice,
    double? studentPrice,
    bool requiresStudentId = false,
    String? eventScope,
  }) async {
    try {
      final response = await ApiClient.post(
        '/events',
        body: {
          'title': title,
          'description': description,
          'event_type': eventType,
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
          'location': location,
          'total_seats': totalSeats,
          'price_per_seat': pricePerSeat,
          'currency': currency,
          'vip_price': vipPrice,
          'image_url': imageUrl,
          'student_price': studentPrice,
          'requires_student_id': requiresStudentId,
          'event_scope': eventScope ?? 'national',
        },
      );

      return response['eventId'] != null;
    } catch (e) {
      print('Warning: Could not create event on backend: $e');
      // Return true to allow local creation even if backend fails
      // This allows the app to work without a full backend implementation
      return true;
    }
  }

  /// Update event (Admin only)
  static Future<bool> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String eventType,
    required DateTime startDate,
    required DateTime endDate,
    required String location,
    required int totalSeats,
    required double pricePerSeat,
    required String currency,
    String? imageUrl,
    double? vipPrice,
    double? studentPrice,
    bool requiresStudentId = false,
    String? eventScope,
  }) async {
    try {
      final response = await ApiClient.put(
        '/events/$eventId',
        body: {
          'title': title,
          'description': description,
          'event_type': eventType,
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
          'location': location,
          'total_seats': totalSeats,
          'price_per_seat': pricePerSeat,
          'currency': currency,
          'vip_price': vipPrice,
          'image_url': imageUrl,
          'student_price': studentPrice,
          'requires_student_id': requiresStudentId,
          'event_scope': eventScope ?? 'national',
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update event: $e');
    }
  }

  /// Delete event (Admin only)
  static Future<bool> deleteEvent(String eventId) async {
    try {
      final response = await ApiClient.delete('/events/$eventId');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete event: $e');
    }
  }

  static Event _parseEventWithSeats(
    Map<String, dynamic> eventData, {
    required List<dynamic> seats,
  }) {
    final eventType = _parseEventType(eventData);
    final totalSeats = _toInt(eventData['total_seats']);
    final availableSeats = _resolveAvailableTickets(eventData, totalSeats);
    final basePrice = _toDouble(eventData['price_per_seat']);
    final parsedVipPrice = eventData['vip_price'] == null
        ? null
        : _toDouble(eventData['vip_price']);

    List<StadiumSection>? stadiumSections;
    List<CinemaSection>? cinemaSections;

    if (eventType == EventType.sports) {
      final fromBackend = _buildStadiumSectionsFromSeats(
        seats: seats,
        fallbackPrice: basePrice,
      );
      stadiumSections = fromBackend.isNotEmpty ? fromBackend : null;
    } else if (eventType == EventType.cinema) {
      final fromBackend = _buildCinemaSectionsFromSeats(
        seats: seats,
        fallbackPrice: basePrice,
      );
      cinemaSections = fromBackend.isNotEmpty ? fromBackend : null;
    }

    return Event(
      id: eventData['id'].toString(),
      title: eventData['title'] ?? '',
      description: eventData['description'] ?? '',
      dateTime: _parseDate(eventData['start_date']),
      location: eventData['location'] ?? '',
      imageUrl: eventData['image_url']?.toString(),
      price: basePrice,
      currency: eventData['currency']?.toString() ?? 'ALL',
      category: _categoryFromEvent(eventData, eventType),
      eventType: eventType,
      totalTickets: totalSeats,
      availableTickets: availableSeats,
      rating: _toDouble(eventData['rating']),
      stadiumSections: stadiumSections,
      cinemaSections: cinemaSections,
      vipPrice: parsedVipPrice,
      studentPrice: eventData['student_price'] == null
          ? null
          : _toDouble(eventData['student_price']),
      requiresStudentId: _toBool(eventData['requires_student_id']),
      eventScope: eventData['event_scope']?.toString() ?? 'national',
    );
  }
}
