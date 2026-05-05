import 'package:flutter/material.dart';

import '../../services/auth_service_backend.dart';
import '../../services/reward_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';
import 'admin_reward_form_screen.dart';

class AdminRewardsScreen extends StatefulWidget {
  const AdminRewardsScreen({super.key});

  @override
  State<AdminRewardsScreen> createState() => _AdminRewardsScreenState();
}

class _AdminRewardsScreenState extends State<AdminRewardsScreen> {
  late Future<List<dynamic>> _rewardsFuture;

  @override
  void initState() {
    super.initState();
    _rewardsFuture = RewardServiceBackend.getAllRewards();
  }

  void _refresh() {
    setState(() {
      _rewardsFuture = RewardServiceBackend.getAllRewards();
    });
  }

  Future<void> _openForm([Map<String, dynamic>? reward]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AdminRewardFormScreen(reward: reward)),
    );
    if (saved == true) {
      _refresh();
    }
  }

  Future<void> _deleteReward(Map<String, dynamic> reward) async {
    final rewardId = reward['id']?.toString();
    final rewardTitle =
        reward['title']?.toString() ?? reward['name']?.toString() ?? 'Reward';

    if (rewardId == null || rewardId.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Reward'),
            content: Text('Delete "$rewardTitle"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    try {
      await RewardServiceBackend.deleteReward(rewardId);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$rewardTitle deleted'),
          backgroundColor: AppColors.primaryOrange,
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();
    if (!authService.isAdmin) {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Rewards'),
        backgroundColor: AppColors.primaryOrange,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _openForm, icon: const Icon(Icons.add)),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _rewardsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorState(
                message: snapshot.error.toString(), onRetry: _refresh);
          }
          final rewards = snapshot.data ?? [];
          if (rewards.isEmpty) {
            return const Center(child: Text('No rewards found.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rewards.length,
            itemBuilder: (context, index) {
              final reward = Map<String, dynamic>.from(rewards[index] as Map);
              final title = reward['title']?.toString() ??
                  reward['name']?.toString() ??
                  'Reward';
              final coins = reward['coins_required']?.toString() ?? '-';
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Coins: $coins'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openForm(reward);
                      } else if (value == 'delete') {
                        _deleteReward(reward);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Failed to load data',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange),
              child: const Text('Retry',
                  style: TextStyle(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}
