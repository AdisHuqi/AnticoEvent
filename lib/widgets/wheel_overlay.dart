import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'wheel_painter.dart';
import 'result_popup.dart';
import '../screens/login_screen.dart';
import '../models/reward.dart';
import '../services/auth_service_backend.dart';
import '../services/wheel_service_backend.dart';
import '../providers/coin_provider.dart';
import '../theme/app_colors.dart';

class WheelOverlay extends StatefulWidget {
  final bool isGuest;

  const WheelOverlay({super.key, required this.isGuest});

  @override
  State<WheelOverlay> createState() => _WheelOverlayState();
}

class _WheelOverlayState extends State<WheelOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Animation<double> _animation = const AlwaysStoppedAnimation<double>(0);
  final _authService = AuthServiceBackend();

  double _currentAngle = 0;
  bool _isSpinning = false;
  bool _canSpin = true;
  DateTime? _nextSpinTime;
  List<Reward> rewards = [];
  Map<String, dynamic>? _pendingSpinResponse;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _controller.addStatusListener(_handleAnimationStatus);
    _loadRewards();
    _initializeCanSpin();
  }

  /// Load rewards from backend
  Future<void> _loadRewards() async {
    try {
      final loadedRewards = await WheelServiceBackend.getRewards();
      if (mounted) {
        setState(() {
          rewards = loadedRewards;
        });
      }
    } catch (e) {
      print('Error loading wheel rewards: $e');
      // Show error but allow user to try spinning anyway
      if (mounted) {
        setState(() {
          rewards = [];
        });
      }
    }
  }

  /// Initialize can spin status
  void _initializeCanSpin() async {
    try {
      final canSpin = await _authService.canSpinWheel();
      final nextSpin = await _authService.getNextSpinTime();
      if (mounted) {
        setState(() {
          _canSpin = canSpin;
          _nextSpinTime = nextSpin;
        });
        print('Wheel Overlay - Can spin: $canSpin, Next spin: $nextSpin');
      }
    } catch (e) {
      print('Wheel Overlay - Error initializing spin status: $e');
      // For new accounts or errors, allow spinning by default
      if (mounted) {
        setState(() {
          _canSpin = true;
          _nextSpinTime = null;
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-evaluate availability in case auth state changed while away
    _initializeCanSpin();
  }

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> spinWheel() async {
    if (_isSpinning || !_canSpin) return;
    if (rewards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rewards are still loading. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _isSpinning = true);

    try {
      final response = await WheelServiceBackend.spinWheel();
      if (response == null) {
        throw Exception('Spin failed');
      }

      final backendPrizeName = response['prize']?.toString() ?? '';
      final parsedBackendIndex = response.containsKey('rewardIndex')
          ? int.tryParse(response['rewardIndex']?.toString() ?? '')
          : null;
      var selectedIndex = (parsedBackendIndex != null &&
              parsedBackendIndex >= 0 &&
              parsedBackendIndex < rewards.length)
          ? parsedBackendIndex
          : rewards.indexWhere(
              (reward) =>
                  reward.name.trim().toLowerCase() ==
                  backendPrizeName.trim().toLowerCase(),
            );

      if (selectedIndex < 0 && widget.isGuest) {
        selectedIndex = rewards.indexWhere(
          (reward) => reward.name.toLowerCase().contains('try again'),
        );
      }
      if (selectedIndex < 0) {
        selectedIndex = 0;
      }

      _pendingSpinResponse = response;

      final segmentAngle = 2 * pi / rewards.length;
      final targetAngle = (rewards.length - selectedIndex - 0.5) * segmentAngle;
      final normalizedCurrent = _currentAngle % (2 * pi);
      var deltaToTarget = targetAngle - normalizedCurrent;
      if (deltaToTarget < 0) {
        deltaToTarget += 2 * pi;
      }
      final finalAngle = _currentAngle + (5 * 2 * pi) + deltaToTarget;

      _animation.removeListener(_updateSpinAngle);
      _animation = Tween<double>(
        begin: _currentAngle,
        end: finalAngle,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
      _animation.addListener(_updateSpinAngle);

      _controller.reset();
      _controller.forward();
    } catch (e) {
      _pendingSpinResponse = null;
      if (mounted) {
        setState(() => _isSpinning = false);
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

  void _updateSpinAngle() {
    if (!mounted) return;
    setState(() => _currentAngle = _animation.value);
  }

  Future<void> _handleAnimationStatus(AnimationStatus status) async {
    if (status != AnimationStatus.completed) {
      return;
    }

    final response = _pendingSpinResponse;
    _pendingSpinResponse = null;
    if (response == null) {
      if (mounted) {
        setState(() => _isSpinning = false);
      }
      return;
    }

    if (!mounted) return;

    final backendCoins = _toInt(response['coins']);
    await context.read<CoinProvider>().syncCoinsFromBackend(backendCoins);

    final coinsWon = _toInt(response['coinsWon']);
    setState(() => _isSpinning = false);
    _initializeCanSpin();
    showCoinResultPopup(
      coinsWon,
      _getRarityFromCoins(coinsWon),
      widget.isGuest,
    );
  }

  String _getRarityFromCoins(int coins) {
    if (coins == 0) return 'Try Again';
    if (coins <= 14) return 'Common';
    if (coins <= 28) return 'Uncommon';
    if (coins <= 70) return 'Rare';
    return 'Legendary';
  }

  void showCoinResultPopup(int coinsWon, String rarity, bool isGuest) {
    showDialog(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text(
          '🎉 Spin Result!',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _getGradientColors(rarity),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    rarity,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (coinsWon > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.monetization_on,
                            color: AppColors.white, size: 32),
                        const SizedBox(width: 8),
                        Text(
                          '+$coinsWon',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      'Try Again Tomorrow',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (isGuest && coinsWon > 0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Login to claim your coins!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                  ),
                ),
              )
            else if (coinsWon > 0)
              Text(
                'Coins added to your account!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        actions: [
          if (isGuest && coinsWon > 0)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const LoginScreen(),
                  ),
                );
              },
              child: const Text(
                'Sign In',
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(_),
            child: const Text(
              'Great!',
              style: TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _getGradientColors(String rarity) {
    return [AppColors.primaryOrange, AppColors.orange40];
  }

  void showResultPopup(Reward reward) {
    showDialog(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (_) => ResultPopup(
        reward: reward.name,
        isGuest: widget.isGuest,
      ),
    );
  }

  String _formatNextSpinTime() {
    final next = _nextSpinTime;
    if (next == null) return '';
    final diff = next.difference(DateTime.now());
    if (diff.inSeconds <= 0) return 'Available now';
    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);
    if (hours > 0) return 'Next spin in ${hours}h ${minutes}m';
    if (minutes > 0) return 'Next spin in ${minutes}m';
    return 'Next spin soon';
  }

  @override
  Widget build(BuildContext context) {
    final wheelPalette = [
      const Color(0xFF00C2FF),
      const Color(0xFFFF6B6B),
      const Color(0xFFFFD166),
      const Color(0xFF06D6A0),
      const Color(0xFF9B5DE5),
      const Color(0xFFF15BB5),
      const Color(0xFFFF9F1C),
      const Color(0xFF118AB2),
    ];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF4E5),
              Color(0xFFFFE3C2),
            ],
          ),
          border: Border.all(color: const Color(0xFFFFC46B), width: 2),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC46B).withOpacity(0.45),
              blurRadius: 18,
              spreadRadius: 3,
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF6B6B),
                      Color(0xFFFFD166),
                      Color(0xFF06D6A0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Daily Spin Bonus',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Spin the Wheel Daily",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Earn coins to redeem exclusive rewards!',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              
              // Wheel
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: wheelPalette,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9F1C).withOpacity(0.35),
                            blurRadius: 16,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Transform.rotate(
                          angle: _currentAngle,
                          child: CustomPaint(
                            size: const Size(250, 250),
                            painter: WheelPainter(
                              rewards: rewards,
                              colors: wheelPalette,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      right: 0,
                      child: Icon(
                        Icons.arrow_forward,
                        size: 36,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Spin Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_isSpinning || !_canSpin) ? null : spinWheel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    disabledBackgroundColor: AppColors.orange20,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    _isSpinning
                      ? "Spinning..."
                      : (_canSpin ? "SPIN NOW" : "Try Again Later"),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!_canSpin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _formatNextSpinTime(),
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Login/Continue as Guest section
              if (widget.isGuest)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.orange20,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Want Better Rewards?',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create an account to unlock exclusive rewards, higher winning chances, and build your spinning streak!',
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
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => const LoginScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Login Now',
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
              const SizedBox(height: 12),

              // Close/Continue button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    widget.isGuest ? 'Continue as Guest' : 'Close',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animation.removeListener(_updateSpinAngle);
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }
}
