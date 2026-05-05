import 'package:anticoplatform/models/auction.dart';
import 'api_client.dart';

/// Auction Service - Fetches auctions from backend
class AuctionServiceBackend {
  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static DateTime _toDate(dynamic value) {
    if (value == null) {
      return DateTime.now();
    }
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }

  static List<dynamic> _extractAuctions(dynamic response) {
    if (response is Map && response['auctions'] is List) {
      return response['auctions'] as List<dynamic>;
    }
    if (response is List) {
      return response;
    }
    return const [];
  }

  /// Get all active auctions
  static Future<List<Auction>> getAllAuctions() async {
    try {
      final response = await ApiClient.get('/auctions');
      final auctionsData = _extractAuctions(response);
      return auctionsData
          .whereType<Map>()
          .map((auction) => _parseAuction(Map<String, dynamic>.from(auction)))
          .toList();
    } catch (e) {
      // Keep the shop usable even if auctions fail.
      print('Warning: Could not fetch auctions: $e');
      return [];
    }
  }

  /// Get auction by ID with bid history
  static Future<Auction?> getAuctionById(String auctionId) async {
    try {
      final response = await ApiClient.get('/auctions/$auctionId');

      if (response is Map && response['auction'] is Map) {
        final bidsResponse = await ApiClient.get('/auctions/$auctionId/bids');
        final bidsData = bidsResponse is Map
            ? (bidsResponse['bids'] as List<dynamic>? ?? const [])
            : const [];

        return _parseAuction(
          Map<String, dynamic>.from(response['auction'] as Map),
          bidsData,
        );
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch auction: $e');
    }
  }

  /// Get auction bids
  static Future<List<dynamic>> getAuctionBids(String auctionId) async {
    try {
      final response = await ApiClient.get('/auctions/$auctionId/bids');

      if (response is Map && response['bids'] is List) {
        return response['bids'] as List<dynamic>;
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch bids: $e');
    }
  }

  /// Place bid on auction
  static Future<bool> placeBid({
    required String auctionId,
    required double bidAmount,
    required String countryCode,
  }) async {
    try {
      final response = await ApiClient.post(
        '/auctions/$auctionId/bid',
        body: {
          'bid_amount': bidAmount,
          'country_code': countryCode,
        },
      );

      return response is Map && response['message'] != null;
    } catch (e) {
      throw Exception('Failed to place bid: $e');
    }
  }

  /// Create auction (Admin only)
  static Future<bool> createAuction({
    required String productId,
    required double startingPrice,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final response = await ApiClient.post(
        '/auctions',
        body: {
          'product_id': productId,
          'starting_price': startingPrice,
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
        },
      );

      return response is Map && response['auctionId'] != null;
    } catch (e) {
      throw Exception('Failed to create auction: $e');
    }
  }

  /// Parse auction from JSON with optional bid history
  static Auction _parseAuction(
    Map<String, dynamic> auctionData, [
    List<dynamic>? bidsData,
  ]) {
    List<Bid> bidHistory = [];
    if (bidsData != null && bidsData.isNotEmpty) {
      bidHistory = bidsData.whereType<Map>().map((bidData) {
        final parsedBid = Map<String, dynamic>.from(bidData);
        return Bid(
          bidderId: parsedBid['user_id']?.toString() ?? '',
          bidderName:
              parsedBid['username'] ?? parsedBid['bidder_name'] ?? 'Anonymous',
          bidderCountryCode: parsedBid['country_code']?.toString(),
          amount: _toDouble(parsedBid['bid_amount']),
          timestamp: _toDate(parsedBid['bid_time'] ?? parsedBid['created_at']),
        );
      }).toList();
    }

    final currentPrice = _toDouble(auctionData['current_price']);
    final startingPrice = _toDouble(auctionData['starting_price']);

    return Auction(
      id: auctionData['id'].toString(),
      productId: auctionData['product_id']?.toString(),
      productName: auctionData['title'] ??
          auctionData['product_name'] ??
          auctionData['name'] ??
          '',
      description: auctionData['description']?.toString() ?? '',
      imageUrl: auctionData['image_url']?.toString(),
      currentBid: currentPrice > 0 ? currentPrice : null,
      startingPrice: startingPrice > 0 ? startingPrice : 0.0,
      closingTime: _toDate(auctionData['end_date']),
      bidHistory: bidHistory,
      category: auctionData['category']?.toString() ?? 'Auction',
    );
  }
}
