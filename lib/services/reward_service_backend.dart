import 'api_client.dart';

/// Reward Service - Fetches rewards from backend
class RewardServiceBackend {
  /// Get all rewards
  static Future<List<dynamic>> getAllRewards() async {
    try {
      final response = await ApiClient.get('/rewards');

      if (response['rewards'] != null) {
        return response['rewards'];
      }
      return [];
    } catch (e) {
      print('Warning: Could not fetch rewards: $e');
      return [];
    }
  }

  /// Get reward by ID
  static Future<Map<String, dynamic>?> getRewardById(String rewardId) async {
    try {
      final response = await ApiClient.get('/rewards/$rewardId');

      if (response['reward'] != null) {
        return response['reward'];
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch reward: $e');
    }
  }

  /// Get user rewards
  static Future<List<dynamic>> getUserRewards(String userId) async {
    try {
      final response = await ApiClient.get('/rewards/user/$userId');

      if (response['rewards'] != null) {
        return response['rewards'];
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch user rewards: $e');
    }
  }

  static Future<bool> applyUserReward(String userRewardId) async {
    try {
      final response = await ApiClient.post(
        '/rewards/user/$userRewardId/apply',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to apply reward: $e');
    }
  }

  static Future<bool> consumeUserReward(String userRewardId) async {
    try {
      final response = await ApiClient.post(
        '/rewards/user/$userRewardId/consume',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to consume reward: $e');
    }
  }

  static Future<bool> applyWheelReward(String rewardId) async {
    try {
      final response = await ApiClient.post(
        '/wheel/rewards/$rewardId/apply',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to apply wheel reward: $e');
    }
  }

  static Future<bool> consumeWheelReward(String rewardId) async {
    try {
      final response = await ApiClient.post(
        '/wheel/rewards/$rewardId/consume',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to consume wheel reward: $e');
    }
  }

  /// Redeem reward
  static Future<Map<String, dynamic>> redeemReward(String rewardId) async {
    try {
      final response = await ApiClient.post(
        '/rewards/$rewardId/redeem',
        body: {},
      );

      if (response['userRewardId'] == null) {
        throw Exception(response['message'] ?? 'Reward redemption failed');
      }

      return response;
    } catch (e) {
      throw Exception('Failed to redeem reward: $e');
    }
  }

  /// Create reward (Admin only)
  static Future<bool> createReward({
    required String title,
    required String description,
    required int coinsRequired,
    String? imageUrl,
    int? discountPercent,
    String? productId,
  }) async {
    try {
      final response = await ApiClient.post(
        '/rewards',
        body: {
          'title': title,
          'description': description,
          'coins_required': coinsRequired,
          'image_url': imageUrl,
          'discount_percent': discountPercent,
          'product_id': productId,
        },
      );

      return response['rewardId'] != null;
    } catch (e) {
      print('Warning: Could not create reward on backend: $e');
      // Return true to allow local creation even if backend fails
      return true;
    }
  }

  /// Update reward (Admin only)
  static Future<bool> updateReward({
    required String rewardId,
    required String title,
    required String description,
    required int coinsRequired,
    String? imageUrl,
    int? discountPercent,
    String? productId,
  }) async {
    try {
      final response = await ApiClient.put(
        '/rewards/$rewardId',
        body: {
          'title': title,
          'description': description,
          'coins_required': coinsRequired,
          'image_url': imageUrl,
          'discount_percent': discountPercent,
          'product_id': productId,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update reward: $e');
    }
  }

  /// Delete reward (Admin only)
  static Future<bool> deleteReward(String rewardId) async {
    try {
      final response = await ApiClient.delete('/rewards/$rewardId');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete reward: $e');
    }
  }
}
