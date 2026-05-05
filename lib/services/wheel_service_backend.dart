import 'api_client.dart';
import '../models/reward.dart';

/// Wheel Service - Manages wheel spins from backend
class WheelServiceBackend {
  /// Get available rewards for the wheel (public endpoint)
  static Future<List<Reward>> getRewards() async {
    try {
      print('Fetching wheel rewards from /wheel/rewards...');
      final response = await ApiClient.get('/wheel/rewards');
      print('Response: $response');

      if (response['rewards'] != null && response['rewards'] is List) {
        final List<dynamic> rewardsList = response['rewards'];
        print('Got ${rewardsList.length} rewards');
        return rewardsList
            .map((reward) {
              print('Parsing reward: $reward');
              return Reward.fromJson(reward as Map<String, dynamic>);
            })
            .toList();
      }

      print('No rewards in response or wrong format');
      return [];
    } catch (e) {
      print('❌ Failed to fetch wheel rewards: $e');
      return [];
    }
  }

  /// Spin the wheel with the selected reward
  static Future<Map<String, dynamic>?> spinWheel({String? selectedReward}) async {
    try {
      final response = await ApiClient.post(
        '/wheel/spin',
        body: {
          if (selectedReward != null) 'selectedReward': selectedReward,
        },
      );

      if (response['spinId'] != null) {
        return {
          'spinId': response['spinId'],
          'prize': response['prize'],
          'coinsWon': response['coinsWon'],
          'coins': response['coins'],
          'rewardIndex': response['rewardIndex'],
        };
      }
      return null;
    } catch (e) {
      throw Exception('Failed to spin wheel: $e');
    }
  }

  /// Get spin history
  static Future<List<dynamic>> getSpinHistory(String userId) async {
    try {
      final response = await ApiClient.get('/wheel/history/$userId');

      if (response['spins'] != null) {
        return response['spins'];
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch spin history: $e');
    }
  }
}
