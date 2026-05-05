import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Simple helper for persisting seat reservations per event + section.
class SeatReservationStorage {
  SeatReservationStorage._internal();

  static final SeatReservationStorage _instance = SeatReservationStorage._internal();

  factory SeatReservationStorage() => _instance;

  static const _keyPrefix = 'seat_reservations_';

  Future<Map<String, List<int>>> loadSectionReservations(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyPrefix$eventId');
    if (raw == null || raw.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((sectionId, value) {
          final seats = <int>[];
          if (value is List) {
            for (final seat in value) {
              if (seat is int) {
                seats.add(seat);
              } else if (seat is num) {
                seats.add(seat.toInt());
              } else if (seat is String) {
                final parsed = int.tryParse(seat);
                if (parsed != null) {
                  seats.add(parsed);
                }
              }
            }
          }
          return MapEntry(sectionId, seats);
        });
      }
    } catch (_) {
      // Ignore decode errors and return empty map
    }

    return {};
  }

  Future<void> addSectionSeats(
    String eventId,
    String sectionId,
    List<int> seatIndexes,
  ) async {
    if (seatIndexes.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final storageKey = '$_keyPrefix$eventId';
    final current = await loadSectionReservations(eventId);
    final existing = current[sectionId] ?? [];
    existing.addAll(seatIndexes);
    current[sectionId] = existing.toSet().toList();
    await prefs.setString(storageKey, jsonEncode(current));
  }
}
