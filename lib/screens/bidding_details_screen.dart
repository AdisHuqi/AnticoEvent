import 'package:flutter/material.dart';
import 'dart:async';
import '../models/auction.dart';
import '../services/auth_service_backend.dart';
import '../services/auction_service_backend.dart';
import '../theme/app_colors.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_image.dart';
import '../utils/guest_action_guard.dart';

/// BiddingDetailsScreen - Shows auction details and allows users to place bids
class BiddingDetailsScreen extends StatefulWidget {
  final Auction auction;

  const BiddingDetailsScreen({
    super.key,
    required this.auction,
  });

  @override
  State<BiddingDetailsScreen> createState() => _BiddingDetailsScreenState();
}

class _BiddingDetailsScreenState extends State<BiddingDetailsScreen> {
  late Auction _currentAuction;
  late TextEditingController _bidController;
  String _selectedCountryCode = 'US';
  String _selectedCountryName = 'United States';
  bool _isPlacingBid = false;
  final _authService = AuthServiceBackend();
  late Timer _countdownTimer;
  late Timer _refreshTimer;
  Duration _timeRemaining = Duration.zero;

  // Full country list with proper names and flags
  final Map<String, String> countries = {
    'US': '🇺🇸 United States',
    'GB': '🇬🇧 United Kingdom',
    'CA': '🇨🇦 Canada',
    'AU': '🇦🇺 Australia',
    'BR': '🇧🇷 Brazil',
    'MX': '🇲🇽 Mexico',
    'DE': '🇩🇪 Germany',
    'FR': '🇫🇷 France',
    'IT': '🇮🇹 Italy',
    'ES': '🇪🇸 Spain',
    'RO': '🇷🇴 Romania',
    'IN': '🇮🇳 India',
    'CN': '🇨🇳 China',
    'JP': '🇯🇵 Japan',
    'KR': '🇰🇷 South Korea',
    'SG': '🇸🇬 Singapore',
    'TH': '🇹🇭 Thailand',
    'NL': '🇳🇱 Netherlands',
    'BE': '🇧🇪 Belgium',
    'CH': '🇨🇭 Switzerland',
    'SE': '🇸🇪 Sweden',
    'NO': '🇳🇴 Norway',
    'DK': '🇩🇰 Denmark',
    'PL': '🇵🇱 Poland',
    'CZ': '🇨🇿 Czech Republic',
    'GR': '🇬🇷 Greece',
    'PT': '🇵🇹 Portugal',
    'TR': '🇹🇷 Turkey',
    'ZA': '🇿🇦 South Africa',
    'NZ': '🇳🇿 New Zealand',
    'AR': '🇦🇷 Argentina',
    'CL': '🇨🇱 Chile',
    'CO': '🇨🇴 Colombia',
    'AE': '🇦🇪 United Arab Emirates',
    'SA': '🇸🇦 Saudi Arabia',
    'IL': '🇮🇱 Israel',
    'KE': '🇰🇪 Kenya',
    'EG': '🇪🇬 Egypt',
  };

  @override
  void initState() {
    super.initState();
    _currentAuction = widget.auction;
    _bidController = TextEditingController();
    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCountdown();
    });
    // Refresh auction data every 5 seconds to get latest bid history
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _refreshAuctionData();
    });
  }

  /// Refresh auction data from backend to get latest bid history
  Future<void> _refreshAuctionData() async {
    try {
      final updatedAuction = await AuctionServiceBackend.getAuctionById(_currentAuction.id);
      if (updatedAuction != null && mounted) {
        setState(() {
          _currentAuction = updatedAuction;
        });
      }
    } catch (e) {
      print('Error refreshing auction data: $e');
    }
  }

  void _updateCountdown() {
    if (mounted) {
      setState(() {
        final now = DateTime.now();
        final difference = _currentAuction.closingTime.difference(now);
        _timeRemaining = difference.isNegative ? Duration.zero : difference;
      });
    }
  }

  String _formatCountdown(Duration duration) {
    if (duration == Duration.zero) {
      return 'AUCTION ENDED';
    }
    
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (days > 0) {
      return '$days day${days > 1 ? 's' : ''} $hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  @override
  void dispose() {
    _bidController.dispose();
    _countdownTimer.cancel();
    _refreshTimer.cancel();
    super.dispose();
  }

  /// Show country picker dialog
  void _showCountryPicker() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Your Country',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: countries.entries.map((entry) {
                    final isSelected = entry.key == _selectedCountryCode;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCountryCode = entry.key;
                          _selectedCountryName = entry.value.split(' ').skip(1).join(' ');
                        });
                        Navigator.pop(context);
                      },
                      child: Container(
                        color: isSelected ? AppColors.primaryOrange : Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Text(
                              entry.value.split(' ')[0],
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                entry.value.split(' ').skip(1).join(' '),
                                style: TextStyle(
                                  color: isSelected ? AppColors.white : AppColors.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check, color: AppColors.white),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Place a bid
  Future<void> _placeBid() async {
    if (_authService.isGuest) {
      GuestActionGuard.showRestriction(context, navigateToLogin: true);
      return;
    }

    if (_bidController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a bid amount')),
      );
      return;
    }

    final bidAmount = double.tryParse(_bidController.text);
    if (bidAmount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid bid amount')),
      );
      return;
    }

    if (bidAmount < _currentAuction.nextMinimumBid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Minimum bid is ${CurrencyFormatter.formatEur2Decimals(_currentAuction.nextMinimumBid)}'),
        ),
      );
      return;
    }

    setState(() {
      _isPlacingBid = true;
    });

    try {
      // Send bid to backend
      final success = await AuctionServiceBackend.placeBid(
        auctionId: _currentAuction.id,
        bidAmount: bidAmount,
        countryCode: _selectedCountryCode,
      );

      if (!mounted) return;

      if (success) {
        // Refresh auction data from backend to get updated bid history
        await _refreshAuctionData();
        
        _bidController.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bid placed successfully! ${CurrencyFormatter.formatEur2Decimals(bidAmount)}'),
            backgroundColor: AppColors.primaryOrange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to place bid')),
        );
      }

      setState(() {
        _isPlacingBid = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isPlacingBid = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = _authService.isGuest;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auction Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Auction item image
            if (_currentAuction.imageUrl != null)
              Container(
                width: double.infinity,
                height: 300,
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  border: Border.all(color: AppColors.textMuted, width: 3),
                ),
                child: AppImage(
                  imageUrl: _currentAuction.imageUrl,
                  fit: BoxFit.cover,
                  fallback: Center(
                    child: Icon(
                      Icons.image_not_supported,
                      size: 80,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Item title
                  Text(
                    _currentAuction.productName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Status and closing time
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _currentAuction.isActive
                              ? AppColors.primaryOrange
                              : AppColors.error,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _currentAuction.isActive ? 'Active' : 'Closed',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Countdown timer - PROMINENT
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _timeRemaining == Duration.zero ? AppColors.error.withOpacity(0.2) : AppColors.primaryOrange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _timeRemaining == Duration.zero ? AppColors.error : AppColors.primaryOrange,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Time Remaining',
                          style: TextStyle(
                            color: _timeRemaining == Duration.zero ? AppColors.error : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatCountdown(_timeRemaining),
                          style: TextStyle(
                            color: _timeRemaining == Duration.zero ? AppColors.error : AppColors.primaryOrange,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Courier',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Description
                  Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentAuction.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Bid information card
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryOrange, width: 2),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Current bid
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Current Bid',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatEur2Decimals(_currentAuction.highestBid),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Next minimum bid
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Next Minimum Bid',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatEur2Decimals(_currentAuction.nextMinimumBid),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Guest warning
                  if (isGuest)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.error),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppColors.error),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              GuestActionGuard.message,
                              style: TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isGuest) const SizedBox(height: 24),

                  // Bid input section
                  if (_currentAuction.isActive && !isGuest) ...[
                    Text(
                      'Place Your Bid',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Country selector with improved UI
                    Text(
                      'Select Your Country',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _showCountryPicker,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primaryOrange, width: 1.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedCountryName,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: AppColors.primaryOrange,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _bidController,
                            enabled: !_isPlacingBid,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  'Min: ${CurrencyFormatter.formatEur2Decimals(_currentAuction.nextMinimumBid)}',
                              hintStyle: TextStyle(color: AppColors.textMuted),
                              filled: true,
                              fillColor: AppColors.orange20,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            style: const TextStyle(color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 56,
                          width: 120,
                          child: ElevatedButton(
                            onPressed: _isPlacingBid ? null : _placeBid,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryOrange,
                              disabledBackgroundColor: AppColors.textMuted,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isPlacingBid
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        AppColors.textSecondary,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Place Bid',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Bid history
                  Text(
                    'Bid History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_currentAuction.bidHistory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No bids yet. Be the first!',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _currentAuction.bidHistory.length,
                      separatorBuilder: (context, index) =>
                          Divider(color: AppColors.orange20),
                      itemBuilder: (context, index) {
                        final bid = _currentAuction.bidHistory[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              // Flag emoji for country
                              if (bid.bidderCountryCode != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: Text(
                                    _getCountryFlag(bid.bidderCountryCode!),
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                ),
                              // Bidder info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bid.bidderName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if ((bid.bidderCountryCode ?? '').isNotEmpty)
                                      Text(
                                        _getCountryName(bid.bidderCountryCode!),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    Text(
                                      _formatTime(bid.timestamp),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Bid amount
                              Text(
                                CurrencyFormatter.formatEur2Decimals(bid.amount),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryOrange,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Format time to readable string
  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  String _getCountryName(String countryCode) {
    final normalized = countryCode.trim().toUpperCase();
    final fullLabel = countries[normalized];
    if (fullLabel == null) {
      return normalized;
    }

    return fullLabel.split(' ').skip(1).join(' ');
  }

  /// Get country flag emoji
  String _getCountryFlag(String countryCode) {
    // Simple mapping for common flags
    final flags = {
      'US': '🇺🇸',
      'BR': '🇧🇷',
      'RO': '🇷🇴',
      'FR': '🇫🇷',
      'UK': '🇬🇧',
      'CN': '🇨🇳',
      'IN': '🇮🇳',
      'DE': '🇩🇪',
    };
    return flags[countryCode] ?? '🌍';
  }
}
