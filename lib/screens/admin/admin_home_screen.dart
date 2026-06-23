import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service_backend.dart';
import '../../providers/cart_provider.dart';
import '../../providers/coin_provider.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';
import 'admin_events_screen.dart';
import 'admin_products_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_reviews_screen.dart';
import 'admin_rewards_screen.dart';
import 'admin_reservations_screen.dart';
import 'admin_tickets_screen.dart';
import 'admin_users_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();
    if (!authService.isAdmin) {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppColors.primaryOrange,
        actions: [
          IconButton(
            onPressed: () async {
              context.read<CartProvider>().resetLocal();
              await context.read<CoinProvider>().reset();
              authService.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushReplacementNamed('/login');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome, ${authService.currentUser?.username ?? 'Admin'}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          _AdminTile(
            title: 'Manage Events',
            subtitle: 'Create and update events',
            icon: Icons.event_note,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminEventsScreen()),
            ),
          ),
          _AdminTile(
            title: 'Manage Products',
            subtitle: 'Create and update products',
            icon: Icons.inventory_2_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminProductsScreen()),
            ),
          ),
          _AdminTile(
            title: 'Manage Users',
            subtitle: 'View registered users',
            icon: Icons.people_outline,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
            ),
          ),
          _AdminTile(
            title: 'Reservations',
            subtitle: 'Monitor bookings and tickets',
            icon: Icons.confirmation_number_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const AdminReservationsScreen()),
            ),
          ),
          _AdminTile(
            title: 'Product Orders',
            subtitle: 'Track and update product delivery states',
            icon: Icons.local_shipping_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminOrdersScreen()),
            ),
          ),
          _AdminTile(
            title: 'Reviews',
            subtitle: 'Hide or delete product and event reviews',
            icon: Icons.rate_review_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminReviewsScreen()),
            ),
          ),
          _AdminTile(
            title: 'Tickets',
            subtitle: 'View issue tickets reported by users',
            icon: Icons.support_agent_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminTicketsScreen()),
            ),
          ),
          _AdminTile(
            title: 'Rewards',
            subtitle: 'Manage rewards and discounts',
            icon: Icons.card_giftcard_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminRewardsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _AdminTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryOrange),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
