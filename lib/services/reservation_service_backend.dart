import 'api_client.dart';

/// Reservation Service - Manages event reservations from backend
class ReservationServiceBackend {
  /// Create reservation
  static Future<bool> createReservation({
    required String eventId,
    required List<int> seatIds,
    required double totalPrice,
  }) async {
    try {
      final response = await ApiClient.post(
        '/reservations',
        body: {
          'event_id': eventId,
          'seat_ids': seatIds,
          'total_price': totalPrice,
        },
      );

      return response['reservationId'] != null;
    } catch (e) {
      throw Exception('Failed to create reservation: $e');
    }
  }

  /// Get user reservations
  static Future<List<dynamic>> getUserReservations(String userId) async {
    try {
      final response = await ApiClient.get('/reservations/user/$userId');

      if (response['reservations'] != null) {
        return response['reservations'];
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch reservations: $e');
    }
  }

  /// Get all reservations (Admin only)
  static Future<List<dynamic>> getAllReservations() async {
    try {
      final response = await ApiClient.get('/reservations');

      if (response['reservations'] != null) {
        return response['reservations'];
      }
      return [];
    } catch (e) {
      // Return empty list instead of throwing for missing endpoint
      print('Warning: Could not fetch reservations: $e');
      return [];
    }
  }

  /// Get reservation details
  static Future<Map<String, dynamic>?> getReservationById(
      String reservationId) async {
    try {
      final response = await ApiClient.get('/reservations/$reservationId');

      if (response['reservation'] != null) {
        return response['reservation'];
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch reservation: $e');
    }
  }

  /// Cancel reservation
  static Future<bool> cancelReservation(String reservationId) async {
    try {
      final response = await ApiClient.delete('/reservations/$reservationId');

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to cancel reservation: $e');
    }
  }

  /// Update reservation status (Admin only)
  static Future<bool> updateReservationStatus({
    required String reservationId,
    required String status,
  }) async {
    try {
      final response = await ApiClient.put(
        '/reservations/$reservationId/admin',
        body: {'status': status},
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update reservation: $e');
    }
  }

  /// Delete reservation (Admin only)
  static Future<bool> deleteReservation(String reservationId) async {
    try {
      final response =
          await ApiClient.delete('/reservations/$reservationId/admin');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete reservation: $e');
    }
  }
}
