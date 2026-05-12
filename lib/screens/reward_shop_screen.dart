import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/coin_reward.dart';
import '../models/event.dart';
import '../models/reward.dart';
import '../providers/coin_provider.dart';
import '../services/auth_service_backend.dart';
import '../services/event_service_backend.dart';
import '../services/reward_service_backend.dart';
import '../theme/app_colors.dart';
import 'cinema_seat_selection_screen.dart';
import 'event_details_screen.dart';
import 'shop_screen.dart';
import 'stadium_seat_selection_screen.dart';

class RewardShopScreen extends StatefulWidget {
  const RewardShopScreen({super.key});

  @override
  State<RewardShopScreen> createState() => _RewardShopScreenState();
}

class _RewardShopScreenState extends State<RewardShopScreen> {
  List<CoinReward> _availableRewards = [];
  final Map<String, String> _backendRewardIds = {};
  Set<String> _redeemedRewardIds = {}; // Track redeemed reward IDs
  bool _isLoading = true;
  String? _error;
  final _authService = AuthServiceBackend();
  List<Reward> _inventoryRewards = [];
  bool _inventoryLoading = true;
  String? _inventoryError;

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
  void initState() {
    super.initState();
    _loadRewards();
    _loadInventory();
  }

  List<CoinReward> _localRewardsList() {
    return [
      CoinReward(
        id: 'reward_free_ticket',
        name: 'Free Event Ticket',
        coinsRequired: 1000,
        description: 'Redeem a free ticket for any event.',
        type: 'perk',
        value: 'Free Ticket',
      ),
      CoinReward(
        id: 'reward_merch_10',
        name: '10% Merchandise Discount',
        coinsRequired: 300,
        description: 'Get 10% off any merchandise purchase.',
        type: 'discount',
        value: '10%',
      ),
      CoinReward(
        id: 'reward_ticket_5',
        name: '5% Ticket Voucher',
        coinsRequired: 200,
        description: 'Save 5% on any ticket purchase.',
        type: 'voucher',
        value: '5%',
      ),
      CoinReward(
        id: 'reward_discount_1',
        name: '1% Discount',
        coinsRequired: 10,
        description: 'Get 1% off any purchase.',
        type: 'discount',
        value: '1%',
      ),
      CoinReward(
        id: 'reward_mystery_box',
        name: 'Antico Shop Mystery Box',
        coinsRequired: 700,
        description: 'Mystery box from the Antico shop.',
        type: 'merchandise',
        value: 'Mystery Box',
      ),
      CoinReward(
        id: 'reward_ticket_40',
        name: '40% Ticket Discount',
        coinsRequired: 850,
        description: 'Get 40% off any ticket.',
        type: 'discount',
        value: '40%',
      ),
    ];
  }

  List<CoinReward> _mapBackendRewards(List<dynamic> rewards) {
    return rewards
        .whereType<Map>()
        .map((reward) {
          final data = Map<String, dynamic>.from(reward);
          final discountPercent = _toDouble(data['discount_percent']);
          final productId = data['product_id']?.toString();
          final type = discountPercent > 0
              ? 'discount'
              : (productId != null && productId.isNotEmpty
                  ? 'merchandise'
                  : 'perk');

          return CoinReward(
            id: data['id']?.toString() ?? '',
            name: data['title']?.toString() ??
                data['name']?.toString() ??
                'Reward',
            coinsRequired: _toInt(data['coins_required']),
            description: data['description']?.toString() ?? '',
            type: type,
            value: discountPercent > 0 ? '${discountPercent.toInt()}%' : null,
          );
        })
        .where((reward) => reward.id.isNotEmpty)
        .toList();
  }

  Future<void> _loadRewards() async {
    try {
      final backendRewards = await RewardServiceBackend.getAllRewards();
      var availableRewards = _mapBackendRewards(backendRewards);

      if (availableRewards.isEmpty) {
        availableRewards = _localRewardsList();
        await _syncRewardsWithBackend();
        final refreshedRewards = await RewardServiceBackend.getAllRewards();
        final refreshedMapped = _mapBackendRewards(refreshedRewards);
        if (refreshedMapped.isNotEmpty) {
          availableRewards = refreshedMapped;
        }
      } else {
        _backendRewardIds
          ..clear()
          ..addEntries(
              availableRewards.map((reward) => MapEntry(reward.id, reward.id)));
      }

      if (mounted) {
        setState(() {
          _availableRewards = availableRewards;
          _redeemedRewardIds = {};
          _error = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load rewards: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadInventory() async {
    if (_authService.isGuest) {
      if (mounted) {
        setState(() {
          _inventoryRewards = [];
          _inventoryLoading = false;
          _inventoryError = null;
        });
      }
      return;
    }

    try {
      if (mounted) {
        setState(() {
          _inventoryLoading = true;
          _inventoryError = null;
        });
      }
      final rewards = await _authService.getUserRewards();
      final filtered = rewards
          .where((r) => r.type != RewardType.noReward)
          .where((r) {
            final text = '${r.name} ${r.description}'.toLowerCase();
            return !text.contains('try again tomorrow') &&
                !text.contains('try again');
          })
          .where((r) => r.isValid)
          .toList();
      if (mounted) {
        setState(() {
          _inventoryRewards = filtered;
          _inventoryLoading = false;
          _redeemedRewardIds.addAll(
            filtered.expand(
              (r) => [
                r.id,
                if (r.catalogRewardId != null) r.catalogRewardId!,
              ],
            ),
          );
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _inventoryError = 'Failed to load inventory: $e';
          _inventoryRewards = [];
          _inventoryLoading = false;
        });
      }
    }
  }

  Color _getRewardColor(String type) {
    switch (type) {
      case 'voucher':
        return AppColors.orange10;
      case 'discount':
        return AppColors.primaryOrange;
      case 'merchandise':
        return AppColors.primaryOrange;
      case 'perk':
        return AppColors.primaryOrange;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _getRewardIcon(String type) {
    switch (type) {
      case 'voucher':
        return Icons.local_offer;
      case 'discount':
        return Icons.local_offer_outlined;
      case 'merchandise':
        return Icons.shopping_bag;
      case 'perk':
        return Icons.star;
      default:
        return Icons.card_giftcard;
    }
  }

  IconData _getInventoryIcon(RewardType type) {
    switch (type) {
      case RewardType.discount:
        return Icons.percent;
      case RewardType.freeTicket:
        return Icons.confirmation_number;
      case RewardType.voucher:
        return Icons.local_offer;
      case RewardType.vipPass:
        return Icons.verified;
      case RewardType.noReward:
        return Icons.block;
    }
  }

  Color _getInventoryColor(RewardType type) {
    switch (type) {
      case RewardType.discount:
        return AppColors.primaryOrange;
      case RewardType.freeTicket:
        return AppColors.primaryOrange;
      case RewardType.voucher:
        return AppColors.orange20;
      case RewardType.vipPass:
        return AppColors.primaryOrange;
      case RewardType.noReward:
        return AppColors.textMuted;
    }
  }

  int? _parseDiscountPercent(CoinReward reward) {
    final raw = reward.value?.toString().replaceAll('%', '').trim();
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  Future<void> _syncRewardsWithBackend() async {
    try {
      final response = await RewardServiceBackend.getAllRewards();
      final backendByTitle = <String, String>{};
      for (final r in response) {
        final titleValue = r['title'] ?? r['name'];
        final idValue = r['id'] ?? r['rewardId'];
        final title = titleValue?.toString() ?? '';
        final id = idValue?.toString() ?? '';
        if (title.isNotEmpty && id.isNotEmpty) {
          backendByTitle[title.toLowerCase()] = id;
        }
      }

      bool createdAny = false;
      for (final local in _availableRewards) {
        final key = local.name.toLowerCase();
        if (!backendByTitle.containsKey(key)) {
          final discountPercent = _parseDiscountPercent(local);
          await RewardServiceBackend.createReward(
            title: local.name,
            description: local.description,
            coinsRequired: local.coinsRequired,
            discountPercent: discountPercent,
            imageUrl: null,
            productId: null,
          );
          createdAny = true;
        }
      }

      final refreshed =
          createdAny ? await RewardServiceBackend.getAllRewards() : response;
      final localByName = <String, String>{
        for (final l in _availableRewards) l.name.toLowerCase(): l.id,
      };
      _backendRewardIds.clear();
      for (final r in refreshed) {
        final titleValue = r['title'] ?? r['name'];
        final idValue = r['id'] ?? r['rewardId'];
        final title = titleValue?.toString() ?? '';
        final id = idValue?.toString() ?? '';
        if (title.isNotEmpty && id.isNotEmpty) {
          final localId = localByName[title.toLowerCase()];
          if (localId != null) {
            _backendRewardIds[localId] = id;
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to sync rewards: $e';
        });
      }
    }
  }

  void _redeemReward(CoinReward reward, CoinProvider provider) async {
    // Check if already redeemed
    if (_redeemedRewardIds.contains(reward.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You have already redeemed this reward!'),
          backgroundColor: AppColors.primaryOrange,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (provider.totalCoins >= reward.coinsRequired) {
      try {
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(child: CircularProgressIndicator()),
          );
        }

        var backendId = _backendRewardIds[reward.id];
        if (backendId == null) {
          await _syncRewardsWithBackend();
          backendId = _backendRewardIds[reward.id];
        }

        if (backendId == null) {
          throw Exception('Reward not found on backend');
        }

        final response = await RewardServiceBackend.redeemReward(backendId);
        final hasBackendCoins = response.containsKey('coins');
        final backendCoins = _toInt(response['coins']);
        await provider.syncCoinsFromBackend(
          hasBackendCoins
              ? backendCoins
              : (provider.totalCoins - reward.coinsRequired),
        );

        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }

        if (mounted) {
          await _loadRewards();
          await _loadInventory();
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Redeemed ${reward.name}!'),
              backgroundColor: AppColors.primaryOrange,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        try {
          final userId = _authService.currentUser?.id;
          if (userId != null) {
            final backendCoins = await _authService.getUserCoins(userId);
            await provider.syncCoinsFromBackend(backendCoins);
          }
        } catch (_) {}

        if (e.toString().toLowerCase().contains('already redeemed') &&
            mounted) {
          await _loadInventory();
        }

        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.toString().toLowerCase().contains('already redeemed')
                    ? 'You already redeemed this reward.'
                    : 'Error: ${e.toString()}',
              ),
              backgroundColor:
                  e.toString().toLowerCase().contains('already redeemed')
                      ? AppColors.primaryOrange
                      : AppColors.error,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins! You need ${reward.coinsRequired - provider.totalCoins} more.',
          ),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showRewardDetails(BuildContext context, CoinReward reward) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getRewardColor(reward.type).withOpacity(0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Icon(
                  _getRewardIcon(reward.type),
                  size: 24,
                  color: _getRewardColor(reward.type),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                reward.name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reward.description,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getRewardColor(reward.type).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getRewardColor(reward.type).withOpacity(0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.monetization_on,
                      color: AppColors.primaryOrange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${reward.coinsRequired} coins required',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  String _formatExpiry(DateTime? date) {
    if (date == null) return 'No expiry';
    return '${date.month}/${date.day}/${date.year}';
  }

  String _rewardText(Reward reward) =>
      '${reward.name} ${reward.description}'.toLowerCase();

  bool _isTicketReward(Reward reward) {
    if (reward.type == RewardType.freeTicket ||
        reward.type == RewardType.voucher ||
        reward.type == RewardType.vipPass) {
      return true;
    }

    final text = _rewardText(reward);
    return text.contains('ticket') ||
        text.contains('event') ||
        text.contains('cinema') ||
        text.contains('movie') ||
        text.contains('stadium') ||
        text.contains('sports') ||
        text.contains('festival') ||
        text.contains('concert');
  }

  bool _isProductReward(Reward reward) {
    if ((reward.productId ?? '').trim().isNotEmpty) {
      return true;
    }

    final text = _rewardText(reward);
    return text.contains('shop') ||
        text.contains('merch') ||
        text.contains('merchandise') ||
        text.contains('product') ||
        text.contains('collectible') ||
        text.contains('box');
  }

  bool _isVipReward(Reward reward) {
    if (reward.type == RewardType.vipPass) {
      return true;
    }

    final text = _rewardText(reward);
    return text.contains('vip');
  }

  double _ticketDiscountPercent(Reward reward) {
    if (reward.type == RewardType.freeTicket) {
      return 100;
    }
    if (reward.type == RewardType.voucher ||
        reward.type == RewardType.discount) {
      return reward.value.clamp(0, 100).toDouble();
    }
    return 0;
  }

  EventType? _preferredEventType(Reward reward) {
    final text = _rewardText(reward);
    if (text.contains('cinema') || text.contains('movie')) {
      return EventType.cinema;
    }
    if (text.contains('stadium') ||
        text.contains('sport') ||
        text.contains('match')) {
      return EventType.sports;
    }
    if (text.contains('festival') ||
        text.contains('concert') ||
        text.contains('music')) {
      return EventType.festival;
    }
    return null;
  }

  void _showBlockingLoader() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _hideBlockingLoader() {
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _consumeInventoryReward(Reward reward) async {
    if (reward.origin == RewardOrigin.shop) {
      await RewardServiceBackend.consumeUserReward(reward.id);
      return;
    }
    if (reward.origin == RewardOrigin.wheel) {
      await RewardServiceBackend.consumeWheelReward(reward.id);
    }
  }

  Future<void> _openShopForReward(Reward reward) async {
    final isDiscountReward = reward.type == RewardType.discount;

    try {
      if (isDiscountReward) {
        _showBlockingLoader();
        if (reward.origin == RewardOrigin.shop) {
          await RewardServiceBackend.applyUserReward(reward.id);
        } else if (reward.origin == RewardOrigin.wheel) {
          await RewardServiceBackend.applyWheelReward(reward.id);
        }
        await _authService.refreshCurrentUser();
        await _loadInventory();
      }
    } catch (e) {
      _hideBlockingLoader();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to use reward: $e'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    _hideBlockingLoader();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ShopScreen()),
    );
  }

  Future<List<Event>> _loadCandidateEvents(Reward reward) async {
    final allEvents = await EventServiceBackend.getAllEvents();
    final preferredType = _preferredEventType(reward);
    final requiresVipOption = _isVipReward(reward);

    return allEvents.where((event) {
      if (!event.hasAvailableTickets || !event.isUpcoming) {
        return false;
      }
      if (preferredType != null && event.eventType != preferredType) {
        return false;
      }
      if (requiresVipOption && !event.hasVipOption) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  Future<Event?> _pickEventForReward(
    Reward reward,
    List<Event> events,
  ) async {
    if (events.isEmpty) {
      return null;
    }
    if (events.length == 1) {
      return events.first;
    }

    return showModalBottomSheet<Event>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return FractionallySizedBox(
          heightFactor: 0.75,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose an event for ${reward.name}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: events.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final event = events[index];
                        return ListTile(
                          tileColor: AppColors.orange10,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: AppColors.orange20),
                          ),
                          title: Text(
                            event.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            '${event.category} • ${event.location}',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppColors.primaryOrange,
                          ),
                          onTap: () => Navigator.pop(sheetContext, event),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openEventRewardFlow(Reward reward) async {
    _showBlockingLoader();
    late final List<Event> events;
    try {
      events = await _loadCandidateEvents(reward);
    } catch (e) {
      _hideBlockingLoader();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load events: $e'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    _hideBlockingLoader();
    if (!mounted) return;

    if (events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No matching events are available right now.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final selectedEvent = await _pickEventForReward(reward, events);
    if (!mounted || selectedEvent == null) return;

    final discountPercent = _ticketDiscountPercent(reward);
    final isVipReward = _isVipReward(reward);
    final isSingleFreeTicketReward =
        reward.type == RewardType.freeTicket || isVipReward;
    final consumeCallback = () async {
      await _consumeInventoryReward(reward);
      await _loadInventory();
    };

    if (selectedEvent.eventType == EventType.cinema) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CinemaSeatSelectionScreen(
            event: selectedEvent,
            bookingDiscountPercent: discountPercent,
            singleFreeTicketReward: isSingleFreeTicketReward,
            vipOnlyReward: isVipReward,
            rewardLabel: reward.name,
            onRewardConsumed: consumeCallback,
            onSeatsSelected: (_) {},
          ),
        ),
      );
      return;
    }

    if (selectedEvent.eventType == EventType.sports) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StadiumSeatSelectionScreen(
            event: selectedEvent,
            bookingDiscountPercent: discountPercent,
            singleFreeTicketReward: isSingleFreeTicketReward,
            vipOnlyReward: isVipReward,
            rewardLabel: reward.name,
            onRewardConsumed: consumeCallback,
            onSeatsSelected: (_) {},
          ),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(
          event: selectedEvent,
          ticketRewardPercent: discountPercent,
          singleFreeTicketReward: isSingleFreeTicketReward,
          vipOnlyReward: isVipReward,
          rewardLabel: reward.name,
          onRewardConsumed: consumeCallback,
        ),
      ),
    );
  }

  Future<void> _useInventoryReward(Reward reward) async {
    if (_isTicketReward(reward)) {
      await _openEventRewardFlow(reward);
      return;
    }

    if (_isProductReward(reward) || reward.type == RewardType.discount) {
      await _openShopForReward(reward);
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This reward does not have a direct page yet.'),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Widget _buildInventorySection() {
    if (_authService.isGuest) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: const Text(
          'Sign in to see your claimed rewards.',
          style: TextStyle(color: AppColors.textPrimary),
        ),
      );
    }

    if (_inventoryLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_inventoryError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Text(
          _inventoryError!,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
      );
    }

    if (_inventoryRewards.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.orange20),
        ),
        child: const Text(
          'No rewards claimed yet.',
          style: TextStyle(color: AppColors.textPrimary),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 240,
          child: ListView.builder(
            itemCount: _inventoryRewards.length,
            itemBuilder: (context, index) {
              final reward = _inventoryRewards[index];
              final color = _getInventoryColor(reward.type);
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.orange10,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.orange20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _getInventoryIcon(reward.type),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reward.name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reward.description,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Expires: ${_formatExpiry(reward.expiresAt)}',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: () => _useInventoryReward(reward),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryOrange,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Use Now',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleRewards = _availableRewards
        .where((reward) => !_redeemedRewardIds.contains(reward.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reward Shop'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 48, color: AppColors.error),
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadRewards,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Consumer<CoinProvider>(
                      builder: (context, coinProvider, _) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryOrange,
                                AppColors.primaryOrange
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Your Coins',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppColors.white.withOpacity(0.9),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.monetization_on,
                                    color: AppColors.white,
                                    size: 30,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${coinProvider.totalCoins}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(
                                          color: AppColors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'My Inventory',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildInventorySection(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (visibleRewards.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(
                            'No rewards available.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 1,
                            childAspectRatio: 2.2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: visibleRewards.length,
                          itemBuilder: (context, index) {
                            final reward = visibleRewards[index];
                            return Consumer<CoinProvider>(
                              builder: (context, coinProvider, _) {
                                final canRedeem = coinProvider.totalCoins >=
                                    reward.coinsRequired;
                                final coinsNeeded = reward.coinsRequired -
                                    coinProvider.totalCoins;

                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        _getRewardColor(reward.type)
                                            .withOpacity(0.7),
                                        _getRewardColor(reward.type)
                                            .withOpacity(0.5),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _getRewardColor(reward.type),
                                      width: 2,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: _getRewardColor(reward.type)
                                                .withOpacity(0.3),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Center(
                                            child: Icon(
                                              _getRewardIcon(reward.type),
                                              size: 28,
                                              color: AppColors.white,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () => _showRewardDetails(
                                                context, reward),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  reward.name,
                                                  style: const TextStyle(
                                                    color: AppColors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  reward.description,
                                                  style: TextStyle(
                                                    color: AppColors.white,
                                                    fontSize: 11,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                if (!canRedeem &&
                                                    !_redeemedRewardIds
                                                        .contains(reward.id))
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 2),
                                                    child: Text(
                                                      'Need $coinsNeeded more',
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textPrimary,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ),
                                                if (_redeemedRewardIds
                                                    .contains(reward.id))
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 2),
                                                    child: Text(
                                                      '✓ Already Redeemed',
                                                      style: const TextStyle(
                                                        color: AppColors.white,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.overlay,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                      Icons.monetization_on,
                                                      size: 12,
                                                      color: AppColors
                                                          .primaryOrange),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    '${reward.coinsRequired}',
                                                    style: const TextStyle(
                                                      color: AppColors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            SizedBox(
                                              height: 28,
                                              width: 80,
                                              child: ElevatedButton(
                                                onPressed: _redeemedRewardIds
                                                        .contains(reward.id)
                                                    ? null
                                                    : (canRedeem
                                                        ? () => _redeemReward(
                                                            reward,
                                                            coinProvider)
                                                        : null),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      _getRewardColor(
                                                          reward.type),
                                                  disabledBackgroundColor:
                                                      AppColors.orange20,
                                                  padding: EdgeInsets.zero,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                  ),
                                                ),
                                                child: Text(
                                                  _redeemedRewardIds
                                                          .contains(reward.id)
                                                      ? 'Redeemed'
                                                      : (canRedeem
                                                          ? 'Redeem'
                                                          : 'Locked'),
                                                  style: const TextStyle(
                                                    color: AppColors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
    );
  }
}
