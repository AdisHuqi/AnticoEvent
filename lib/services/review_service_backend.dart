import 'api_client.dart';

class ReviewEligibility {
  final bool eligible;
  final bool requiresVerification;
  final String message;
  final String? verificationLocation;

  const ReviewEligibility({
    required this.eligible,
    required this.requiresVerification,
    required this.message,
    this.verificationLocation,
  });
}

/// Review Service - Manages reviews from backend
class ReviewServiceBackend {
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

  static Future<ReviewEligibility> getReviewEligibility({
    required String type,
    required String itemId,
  }) async {
    try {
      final response =
          await ApiClient.get('/reviews/eligibility/$type/$itemId');
      return ReviewEligibility(
        eligible: _toBool(response['eligible']),
        requiresVerification: _toBool(response['requires_verification']),
        message: response['message']?.toString() ??
            'Review verification is required for this item.',
        verificationLocation: response['verification_location']?.toString(),
      );
    } catch (e) {
      throw Exception('Failed to check review eligibility: $e');
    }
  }

  /// Get reviews for an item
  static Future<List<dynamic>> getReviewsByItem({
    required String type,
    required String itemId,
  }) async {
    try {
      final response = await ApiClient.get('/reviews/$type/$itemId');

      if (response['reviews'] != null) {
        return response['reviews'];
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch reviews: $e');
    }
  }

  /// Create review
  static Future<bool> createReview({
    String? productId,
    String? auctionId,
    String? eventId,
    required int rating,
    String? comment,
    bool isAnonymous = false,
    String? verificationCode,
  }) async {
    try {
      // Validate that at least one item ID is provided
      if (productId == null && auctionId == null && eventId == null) {
        throw Exception(
            'Must provide at least one of: productId, auctionId, or eventId');
      }

      // Validate rating is between 1 and 5
      if (rating < 1 || rating > 5) {
        throw Exception('Rating must be between 1 and 5');
      }

      // Validate comment is not empty
      if (comment == null || comment.trim().isEmpty) {
        throw Exception('Comment cannot be empty');
      }

      final body = {
        'rating': rating,
        'comment': comment.trim(),
        'is_anonymous': isAnonymous,
      };

      if (verificationCode != null && verificationCode.trim().isNotEmpty) {
        body['verification_code'] = verificationCode.trim();
      }

      // Convert string IDs to integers and add only non-null item IDs
      if (productId != null) {
        body['product_id'] = _parseId(productId);
      }
      if (auctionId != null) {
        body['auction_id'] = _parseId(auctionId);
      }
      if (eventId != null) {
        body['event_id'] = _parseId(eventId);
      }

      final response = await ApiClient.post(
        '/reviews',
        body: body,
      );

      // Check for successful response
      if (response['success'] == true ||
          response['reviewId'] != null ||
          response['id'] != null) {
        return true;
      }

      // If response exists but doesn't indicate success, still consider it a success
      // as some backends may return 200 with just the created review data
      return response.isNotEmpty;
    } catch (e) {
      rethrow; // Re-throw to preserve original error message
    }
  }

  /// Parse ID from string format (e.g., 'p3' -> 3, 'a5' -> 5, or '1' -> 1)
  static int _parseId(String id) {
    // Try to extract numeric part from string like 'p3', 'a5', etc.
    final numericPart = id.replaceAll(RegExp(r'[^0-9]'), '');
    if (numericPart.isNotEmpty) {
      return int.parse(numericPart);
    }
    // If no numeric part found, try parsing the whole string as integer
    return int.parse(id);
  }

  /// Update review
  static Future<bool> updateReview({
    required String reviewId,
    required int rating,
    String? comment,
  }) async {
    try {
      final response = await ApiClient.put(
        '/reviews/$reviewId',
        body: {
          'rating': rating,
          'comment': comment,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update review: $e');
    }
  }

  /// Delete review
  static Future<bool> deleteReview(String reviewId) async {
    try {
      final response = await ApiClient.delete('/reviews/$reviewId');

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete review: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getAllReviewsAdmin() async {
    try {
      final response = await ApiClient.get('/reviews/admin/all');
      final reviews = response['reviews'];
      if (reviews is! List) {
        return const [];
      }

      return reviews
          .whereType<Map>()
          .map((review) => Map<String, dynamic>.from(review))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch admin reviews: $e');
    }
  }

  static Future<bool> setReviewVisibilityAdmin({
    required String reviewId,
    required bool isHidden,
  }) async {
    try {
      final response = await ApiClient.put(
        '/reviews/$reviewId/admin/visibility',
        body: {'is_hidden': isHidden},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update review visibility: $e');
    }
  }

  static Future<bool> deleteReviewAdmin(String reviewId) async {
    try {
      final response = await ApiClient.delete('/reviews/$reviewId/admin');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete review: $e');
    }
  }

  static String getAdminReviewType(Map<String, dynamic> review) {
    if (_toInt(review['product_id']) > 0) {
      return 'Product';
    }
    if (_toInt(review['event_id']) > 0) {
      return 'Event';
    }
    if (_toInt(review['auction_id']) > 0) {
      return 'Auction';
    }
    return 'Review';
  }

  static String getAdminReviewItemTitle(Map<String, dynamic> review) {
    final productTitle = review['product_title']?.toString().trim();
    if (productTitle != null && productTitle.isNotEmpty) {
      return productTitle;
    }

    final eventTitle = review['event_title']?.toString().trim();
    if (eventTitle != null && eventTitle.isNotEmpty) {
      return eventTitle;
    }

    final auctionTitle = review['auction_title']?.toString().trim();
    if (auctionTitle != null && auctionTitle.isNotEmpty) {
      return auctionTitle;
    }

    return 'Unknown item';
  }

  static bool isReviewHidden(Map<String, dynamic> review) {
    return _toBool(review['is_hidden']);
  }
}
