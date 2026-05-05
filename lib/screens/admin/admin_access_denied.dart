import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service_backend.dart';
import '../../providers/cart_provider.dart';
import '../../providers/coin_provider.dart';
import '../../theme/app_colors.dart';

class AdminAccessDeniedScreen extends StatelessWidget {
  const AdminAccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Access'),
        backgroundColor: AppColors.primaryOrange,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Access denied',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                authService.isLoggedIn
                    ? 'Your account does not have admin permissions.'
                    : 'Please sign in with an admin account.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  context.read<CartProvider>().resetLocal();
                  await context.read<CoinProvider>().reset();
                  authService.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushReplacementNamed('/login');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                ),
                child: const Text('Go to Login', style: TextStyle(color: AppColors.textPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
