import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/coin_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/currency_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/admin/admin_home_screen.dart';
import 'services/auth_service_backend.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize CoinProvider before running the app
  final coinProvider = CoinProvider();
  await coinProvider.initialize();

  runApp(AnticoEventApp(coinProvider: coinProvider));
}

/// Main AnticoEvent Application
/// A gamified event reservation and merchandise platform with Wheel of Fortune
class AnticoEventApp extends StatelessWidget {
  final CoinProvider coinProvider;

  const AnticoEventApp({
    super.key,
    required this.coinProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: coinProvider),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CurrencyProvider()),
      ],
      child: MaterialApp(
        title: 'AnticoEvent',
        theme: AppTheme.build(),
        debugShowCheckedModeBanner: false,
        home: _getInitialScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeScreen(),
          '/admin': (context) => const AdminHomeScreen(),
        },
      ),
    );
  }

  /// Determine initial screen based on auth state
  Widget _getInitialScreen() {
    final authService = AuthServiceBackend();
    if (authService.isLoggedIn) {
      return authService.isAdmin ? const AdminHomeScreen() : const HomeScreen();
    } else {
      return const LoginScreen();
    }
  }
}
