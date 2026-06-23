import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/cart_provider.dart';
import 'providers/coin_provider.dart';
import 'providers/currency_provider.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/admin/admin_login_screen.dart';
import 'services/auth_service_backend.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final coinProvider = CoinProvider();
  await coinProvider.initialize();

  runApp(AnticoAdminApp(coinProvider: coinProvider));
}

class AnticoAdminApp extends StatelessWidget {
  final CoinProvider coinProvider;

  const AnticoAdminApp({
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
        title: 'Antico Admin',
        theme: AppTheme.build(),
        debugShowCheckedModeBanner: false,
        home: _initialScreen(),
      ),
    );
  }

  Widget _initialScreen() {
    final authService = AuthServiceBackend();
    return authService.isAdmin
        ? const AdminHomeScreen()
        : const AdminLoginScreen();
  }
}
