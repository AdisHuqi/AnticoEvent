import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service_backend.dart';
import '../providers/coin_provider.dart';
import '../providers/cart_provider.dart';
import 'home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'register_screen.dart';
import '../theme/app_colors.dart';

/// LoginScreen - Handles user login or guest access
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _authService = AuthServiceBackend();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberDevice = false;
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validate identifier format (email or username)
  bool _isValidIdentifier(String value) {
    if (value.contains('@')) {
      final emailRegex =
          RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
      return emailRegex.hasMatch(value);
    }
    final usernameRegex = RegExp(r'^[a-zA-Z0-9._-]{3,}$');
    return usernameRegex.hasMatch(value);
  }

  /// Handle login action
  void _handleLogin() async {
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Validation
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please fill in all fields';
        _isLoading = false;
      });
      return;
    }

    if (!_isValidIdentifier(email)) {
      setState(() {
        _errorMessage = 'Please enter a valid email or username';
        _isLoading = false;
      });
      return;
    }

    // Attempt login (user first, then admin fallback)
    try {
      bool success = await _authService.loginUser(email: email, password: password);
      if (!success) {
        success = await _authService.adminLogin(email: email, password: password);
      }

      if (success && mounted) {
        context.read<CartProvider>().resetLocal();

        // Load user coins from backend
        try {
          final userId = _authService.currentUser!.id;
          final coins = await _authService.getUserCoins(userId);

          // Load coins into provider
          if (mounted) {
            await context.read<CoinProvider>().syncCoinsFromBackend(coins);
          }
        } catch (e) {
          print('Error loading coins: $e');
        }

        // Login successful - navigate to home
        if (mounted) {
          final isAdmin = _authService.currentUser?.isAdmin == true;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => isAdmin ? const AdminHomeScreen() : const HomeScreen(),
            ),
          );
        }
      } else if (mounted) {
        setState(() {
          _errorMessage = 'Invalid credentials';
          _isLoading = false;
        });
      }
    } catch (e) {
      final errorText = e.toString();
      final shouldTryAdmin = errorText.contains('Unauthorized') ||
          errorText.contains('Validation error') ||
          errorText.contains('Invalid request');

      if (shouldTryAdmin) {
        try {
          final adminSuccess = await _authService.adminLogin(
            email: email,
            password: password,
          );
          if (adminSuccess && mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const AdminHomeScreen()),
            );
            return;
          }
        } catch (_) {
          // Fall through to show invalid credentials message below.
        }
      }

      if (mounted) {
        setState(() {
          _errorMessage = shouldTryAdmin ? 'Invalid credentials' : 'Login error: $errorText';
          _isLoading = false;
        });
      }
    }
  }

  /// Handle guest login
  void _handleGuestLogin() async {
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });

    try {
      await context.read<CoinProvider>().reset();
      context.read<CartProvider>().resetLocal();
      await _authService.loginAsGuest();

      if (!context.mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Guest login error: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: 24.0,
          vertical: MediaQuery.of(context).padding.top + 32,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo/Title
            Container(
              padding: const EdgeInsets.only(bottom: 32),
              child: Column(
                children: [
                  SizedBox(
                    height: 340,
                    child: Image.asset(
                      'assets/images/antico_event_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Email Field
            TextField(
              controller: _emailController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Username or Email',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.orange10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.orange20),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.primaryOrange, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              enabled: !_isLoading,
            ),
            const SizedBox(height: 16),

            // Password Field
            TextField(
              controller: _passwordController,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Password',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.orange10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.orange20),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.orange20),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.primaryOrange, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              enabled: !_isLoading,
            ),
            const SizedBox(height: 8),

            // Remember device
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _rememberDevice = !_rememberDevice;
                        });
                      },
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _rememberDevice,
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _rememberDevice = value ?? false;
                              });
                            },
                      activeColor: AppColors.primaryOrange,
                      side: const BorderSide(color: AppColors.textMuted),
                    ),
                    const Text(
                      'Remember this device',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Error Message
            if (_errorMessage.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.error),
                ),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),

            // Login Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.white,
                          ),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Sign In',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Divider with text
            Row(
              children: const [
                Expanded(child: Divider(color: AppColors.divider)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'OR',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
                Expanded(child: Divider(color: AppColors.divider)),
              ],
            ),
            const SizedBox(height: 16),

            // Guest Login Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _handleGuestLogin,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primaryOrange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Continue as Guest',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Register Link
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Don\'t have an account? ',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Register',
                    style: TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
