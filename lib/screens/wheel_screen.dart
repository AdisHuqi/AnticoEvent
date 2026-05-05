import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/auth_service_backend.dart';
import '../services/wheel_service_backend.dart';
import '../models/reward.dart';
import '../providers/coin_provider.dart';
import '../theme/app_colors.dart';
import 'package:provider/provider.dart';


class WheelScreen extends StatefulWidget {
  final VoidCallback onWheelComplete;
  final bool isGuestOnly;

  const WheelScreen({
    super.key,
    required this.onWheelComplete,
    this.isGuestOnly = false,
  });

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _wheelController;
  late Animation<double> _wheelAnimation;

  final _authService = AuthServiceBackend();
  bool _isSpinning = false;
  bool _hasSpunToday = false;
  Reward? _selectedReward;
  DateTime? _nextSpinTime;
  List<Reward> _rewards = [];
  Timer? _countdownTimer;
  Duration _timeUntilNextSpin = Duration.zero;
  double _finalWheelAngle = 0; // Store final angle after spin

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialize animation controller for wheel spin
    _wheelController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    );

    _wheelAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _wheelController, curve: Curves.easeOutQuad),
    );

    _initializeWheel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh wheel state when app comes to foreground
      _initializeWheel();
    }
  }

  /// Initialize wheel state
  void _initializeWheel() async {
    try {
      final rewards = await WheelServiceBackend.getRewards();
      final canSpin = await _authService.canSpinWheel();
      final nextSpin = await _authService.getNextSpinTime();
      final todaysReward = await _loadTodaysRewardFromBackend();

      if (mounted) {
        setState(() {
          _rewards = rewards;
          // For new accounts, canSpin should be true, so hasSpunToday should be false
          _hasSpunToday = !canSpin;
          _nextSpinTime = nextSpin;
          _selectedReward = todaysReward;
          
          _startCountdownTimer();
        });
      }
    } catch (e) {
      print('Error initializing wheel: $e');
      if (mounted) {
        setState(() {
          _rewards = [];
          _hasSpunToday = false; // Allow spinning by default if error
        });
      }
    }
  }

  /// Start countdown timer for next spin
  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _updateCountdown();
    
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateCountdown();
    });
  }

  /// Update countdown duration
  void _updateCountdown() {
    if (_nextSpinTime == null) {
      _timeUntilNextSpin = Duration.zero;
      return;
    }

    final now = DateTime.now();
    final difference = _nextSpinTime!.difference(now);

    setState(() {
      _timeUntilNextSpin = difference.isNegative ? Duration.zero : difference;
      
      // Stop timer if countdown is over
      if (_timeUntilNextSpin == Duration.zero && _hasSpunToday) {
        _countdownTimer?.cancel();
      }
    });
  }

  /// Format duration to readable time string
  String _formatDuration(Duration duration) {
    if (duration == Duration.zero) {
      return 'Ready!';
    }
    
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wheelController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  /// Spin the wheel
  Future<void> _spinWheel() async {
    if (_isSpinning || _hasSpunToday) return;
    if (_rewards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rewards are still loading. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSpinning = true;
    });

    try {
      final response = await WheelServiceBackend.spinWheel();
      if (response == null) {
        throw Exception('Spin failed');
      }

      final backendPrizeName = response['prize']?.toString() ?? '';
      final isGuest = widget.isGuestOnly || _authService.isGuest;
      final parsedBackendIndex = response.containsKey('rewardIndex')
          ? int.tryParse(response['rewardIndex']?.toString() ?? '')
          : null;
      var selectedRewardIndex = (parsedBackendIndex != null &&
              parsedBackendIndex >= 0 &&
              parsedBackendIndex < _rewards.length)
          ? parsedBackendIndex
          : _rewards.indexWhere(
              (reward) =>
                  reward.name.trim().toLowerCase() ==
                  backendPrizeName.trim().toLowerCase(),
            );
      if (selectedRewardIndex < 0 && isGuest) {
        selectedRewardIndex = _rewards.indexWhere(
          (reward) => reward.name.toLowerCase().contains('try again'),
        );
      }
      if (selectedRewardIndex < 0) {
        selectedRewardIndex = 0;
      }

      final random = math.Random();
      final anglePerReward = (2 * math.pi) / _rewards.length;
      final targetAngle =
          (_rewards.length - selectedRewardIndex - 0.5) * anglePerReward;
      final normalizedCurrent = _finalWheelAngle % (2 * math.pi);
      var deltaToTarget = targetAngle - normalizedCurrent;
      if (deltaToTarget < 0) {
        deltaToTarget += 2 * math.pi;
      }
      final fullRotations = 5 + random.nextDouble() * 3;
      final finalAngle =
          _finalWheelAngle + (fullRotations * 2 * math.pi) + deltaToTarget;

      _wheelController.reset();
      _wheelAnimation =
          Tween<double>(begin: _finalWheelAngle, end: finalAngle).animate(
        CurvedAnimation(parent: _wheelController, curve: Curves.easeOutQuad),
      );

      _wheelController.forward().then((_) {
        _handleCompletedSpin(
          finalAngle: finalAngle,
          isGuest: isGuest,
          response: response,
        );
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSpinning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().toLowerCase().contains('already spun')
                ? 'You already spun today.'
                : 'Spin failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleCompletedSpin({
    required double finalAngle,
    required bool isGuest,
    required Map<String, dynamic> response,
  }) async {
    try {
      final targetReward = _rewardFromBackendPrize(
        response['prize']?.toString() ?? '',
        _toDouble(response['coinsWon']),
      );

      if (mounted) {
        final backendCoins = _toInt(response['coins']);
        await context.read<CoinProvider>().syncCoinsFromBackend(backendCoins);
        final nextTime = await _authService.getNextSpinTime();

        setState(() {
          _isSpinning = false;
          _selectedReward = targetReward;
          _hasSpunToday = true;
          _nextSpinTime = nextTime;
          _finalWheelAngle = finalAngle;
        });
        _startCountdownTimer();

        _showRewardDialog(targetReward, isGuest: widget.isGuestOnly || isGuest);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSpinning = false;
          _finalWheelAngle = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().toLowerCase().contains('already spun')
                ? 'You already spun today.'
                : 'Spin failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<Reward?> _loadTodaysRewardFromBackend() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) return null;

    try {
      final history = await WheelServiceBackend.getSpinHistory(userId);
      if (history.isEmpty) return null;

      final today = DateTime.now();
      for (final raw in history) {
        final spin = Map<String, dynamic>.from(raw as Map);
        final spinDate = DateTime.tryParse(spin['spin_date']?.toString() ?? '');
        if (spinDate == null) continue;
        if (spinDate.year == today.year &&
            spinDate.month == today.month &&
            spinDate.day == today.day) {
          return _rewardFromBackendPrize(
            spin['result']?.toString() ?? '',
            _toDouble(spin['coins_won']),
          );
        }
      }
    } catch (_) {}

    return null;
  }

  Reward _rewardFromBackendPrize(String prize, double coinsWon) {
    final normalized = prize.toLowerCase();
    if (coinsWon > 0) {
      return Reward(
        id: 'wheel_${prize.replaceAll(' ', '_')}',
        name: '${coinsWon.toInt()} Coins',
        description: 'Won $prize from today\'s spin.',
        type: RewardType.voucher,
        value: coinsWon,
      );
    }
    if (normalized.contains('discount')) {
      final match = RegExp(r'(\d+)').firstMatch(prize);
      final value = double.tryParse(match?.group(1) ?? '0') ?? 0.0;
      return Reward(
        id: 'wheel_discount_$value',
        name: prize,
        description: 'Won $prize from today\'s spin.',
        type: RewardType.discount,
        value: value,
      );
    }
    if (normalized.contains('free')) {
      return Reward(
        id: 'wheel_free_product',
        name: prize,
        description: 'Won $prize from today\'s spin.',
        type: RewardType.freeTicket,
        value: 1,
      );
    }
    return Reward(
      id: 'wheel_misc_${prize.replaceAll(' ', '_')}',
      name: prize,
      description: 'Won $prize from today\'s spin.',
      type: RewardType.noReward,
      value: 0,
    );
  }

  /// Show reward result dialog with transparent background
  void _showRewardDialog(Reward reward, {bool isGuest = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Blurred background with slight overlay
            Container(
              color: AppColors.black.withOpacity(0.75),
            ),
            // Centered content card
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withOpacity(0.35),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Reward icon
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isGuest ? AppColors.primaryOrange : AppColors.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isGuest ? Icons.schedule : Icons.card_giftcard,
                          size: 48,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Reward title
                      Text(
                        reward.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),

                      // Reward description
                      Text(
                        reward.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Sign in prompt for guests or better rewards message
                      if (isGuest)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.orange10,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.orange20),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Sign in for Better Rewards!',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Create an account to unlock exclusive rewards, discounts, and daily spins!',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    // Navigate to login/register
                                    widget.onWheelComplete();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryOrange,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    'Sign In Now',
                                    style: TextStyle(
                                      color: AppColors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),

                      // Continue button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            widget.onWheelComplete();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            isGuest ? 'Continue as Guest' : 'Continue to Platform',
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Wheel of Fortune',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              // Information banner about daily rewards
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.orange20,
                  border: Border.all(color: AppColors.primaryOrange, width: 1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: AppColors.primaryOrange, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Rewards change every day - spin daily to discover new coin amounts!',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Wheel section
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.orange20,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.orange30),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Spin the Wheel Daily',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Win coin rewards: 10, 15, 20, 50, or try again tomorrow.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: AppColors.textPrimary),
                          onPressed: _initializeWheel,
                          tooltip: 'Refresh spin status',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Wheel visualization
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Spinning wheel
                          AnimatedBuilder(
                            animation: _wheelAnimation,
                            builder: (context, child) {
                              // Use final angle if spin completed, otherwise use animation value
                              final angle = _isSpinning ? _wheelAnimation.value : _finalWheelAngle;
                              return Transform.rotate(
                                angle: angle,
                                child: SizedBox(
                                  width: 280,
                                  height: 280,
                                  child: CustomPaint(
                                    painter: WheelPainter(
                                      rewards: _rewards,
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryOrange,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primaryOrange.withOpacity(0.5),
                                              blurRadius: 10,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.touch_app,
                                          color: AppColors.white,
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          // Pointer at right side (stays fixed while wheel spins)
                          Positioned(
                            right: 0,
                            child: CustomPaint(
                              painter: PointerPainter(),
                              size: const Size(30, 100),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Rewards info
                    Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_downward,
                            color: AppColors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Spin Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: (_isSpinning || _hasSpunToday)
                            ? null
                            : _spinWheel,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          disabledBackgroundColor: AppColors.textMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          _isSpinning
                              ? 'Spinning...'
                              : _hasSpunToday
                                  ? 'Already spun today'
                                  : 'SPIN NOW',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    // Status message
                    if (_hasSpunToday && _nextSpinTime != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'Next spin available tomorrow',
                          style: TextStyle(
                            color: AppColors.primaryOrange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Today's Rewards Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Winnings",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Get today's rewards
                    Builder(
                      builder: (context) {
                        final todaysRewards = _selectedReward != null ? [_selectedReward!] : [];

                        if (todaysRewards.isEmpty && _selectedReward == null) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                'No rewards won today yet. Spin the wheel!',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }

                        // Show selected reward
                        if (_selectedReward != null) {
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.orange20,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.textPrimary,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryOrange,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _getRewardIcon(_selectedReward!.type),
                                    color: AppColors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selectedReward!.name,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _selectedReward!.description,
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Countdown Timer Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next Spin Available In',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Timer display
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                      decoration: BoxDecoration(
                        color: AppColors.orange20,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _timeUntilNextSpin == Duration.zero
                              ? AppColors.primaryOrange
                              : AppColors.primaryOrange,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              _formatDuration(_timeUntilNextSpin),
                              style: TextStyle(
                                color: _timeUntilNextSpin == Duration.zero
                                    ? AppColors.primaryOrange
                                    : AppColors.primaryOrange,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _timeUntilNextSpin == Duration.zero
                                  ? '✓ Ready to spin!'
                                  : 'Time until next spin',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  /// Get icon for reward type
  IconData _getRewardIcon(RewardType type) {
    switch (type) {
      case RewardType.discount:
        return Icons.percent;
      case RewardType.freeTicket:
        return Icons.confirmation_number;
      case RewardType.voucher:
        return Icons.card_giftcard;
      case RewardType.vipPass:
        return Icons.verified;
      case RewardType.noReward:
        return Icons.block;
    }
  }
}

/// Custom painter for the wheel
class WheelPainter extends CustomPainter {
  final List<Reward> rewards;

  WheelPainter({
    required this.rewards,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw wheel sections (rotation is handled by Transform.rotate widget)
    if (rewards.isEmpty) {
      return;
    }
    final anglePerSlice = (2 * math.pi) / rewards.length;
    final colors = [
      AppColors.primaryOrange,
      AppColors.primaryOrange,
      AppColors.primaryOrange,
      AppColors.primaryOrange,
      AppColors.primaryOrange,
    ];

    for (int i = 0; i < rewards.length; i++) {
      final startAngle = i * anglePerSlice;
      final sweepAngle = anglePerSlice;

      // Draw slice
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw outer border
      final borderPaint = Paint()
        ..color = AppColors.orange30
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Draw separator line between slices
      final separatorPaint = Paint()
        ..color = AppColors.white.withOpacity(0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      final separatorStart = center;
      final separatorEnd = Offset(
        center.dx + radius * math.cos(startAngle),
        center.dy + radius * math.sin(startAngle),
      );
      canvas.drawLine(separatorStart, separatorEnd, separatorPaint);

      // Draw label (reward name)
      final angle = startAngle + sweepAngle / 2;
      final labelRadius = radius * 0.65;
      final labelX = center.dx + labelRadius * math.cos(angle);
      final labelY = center.dy + labelRadius * math.sin(angle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: rewards[i].name.replaceAll(' ', '\n'),
          style: TextStyle(
            color: AppColors.black,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                color: AppColors.white.withOpacity(0.6),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          labelX - textPainter.width / 2,
          labelY - textPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(WheelPainter oldDelegate) =>
      oldDelegate.rewards != rewards;
}

/// Pointer/indicator painter - stays fixed pointing down
class PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Draw yellow triangle pointing right (from right side of wheel)
    final pointerPaint = Paint()
      ..color = AppColors.primaryOrange
      ..style = PaintingStyle.fill;

    final pointerSize = 15.0;
    final pointerPath = Path();
    pointerPath.moveTo(size.width, center.dy - pointerSize / 2); // Top point
    pointerPath.lineTo(size.width, center.dy + pointerSize / 2); // Bottom point
    pointerPath.lineTo(size.width - pointerSize, center.dy); // Left point (into wheel)
    pointerPath.close();

    canvas.drawPath(pointerPath, pointerPaint);

    // Add border/glow
    final pointerBorder = Paint()
      ..color = AppColors.primaryOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawPath(pointerPath, pointerBorder);
  }

  @override
  bool shouldRepaint(PointerPainter oldDelegate) => false;
}
