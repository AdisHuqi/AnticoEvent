import 'package:flutter/material.dart';
import '../services/payment_service_backend.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';

class PaymentResultScreen extends StatefulWidget {
  final bool success;

  const PaymentResultScreen({
    super.key,
    required this.success,
  });

  @override
  State<PaymentResultScreen> createState() => _PaymentResultScreenState();
}

class _PaymentResultScreenState extends State<PaymentResultScreen> {
  late Future<Map<String, dynamic>> _confirmationFuture;

  @override
  void initState() {
    super.initState();
    final sessionId = _stripeSessionId();
    _confirmationFuture = widget.success && sessionId != null
        ? PaymentServiceBackend.confirmStripeCheckout(sessionId)
        : Future.error('Missing Stripe session');
  }

  String? _stripeSessionId() {
    final direct = Uri.base.queryParameters['session_id'];
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }

    final fragment = Uri.base.fragment;
    final queryIndex = fragment.indexOf('?');
    if (queryIndex == -1) {
      return null;
    }

    return Uri.splitQueryString(
        fragment.substring(queryIndex + 1))['session_id'];
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: widget.success
                ? FutureBuilder<Map<String, dynamic>>(
                    future: _confirmationFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _ResultContent(
                          icon: Icons.hourglass_top,
                          iconColor: AppColors.primaryOrange,
                          title: 'Confirming payment',
                          message: 'Please wait while we finish your purchase.',
                          buttonLabel: null,
                          onPressed: null,
                        );
                      }

                      if (snapshot.hasError) {
                        return _ResultContent(
                          icon: Icons.error_outline,
                          iconColor: AppColors.error,
                          title: 'Payment needs attention',
                          message:
                              'Stripe received the payment, but the app could not finish the order. Try again from your profile or contact support.',
                          buttonLabel: 'Back Home',
                          onPressed: _goHome,
                        );
                      }

                      final type = snapshot.data?['type']?.toString();
                      final noun = type == 'product' ? 'order' : 'booking';
                      return _ResultContent(
                        icon: Icons.check_circle_outline,
                        iconColor: AppColors.primaryOrange,
                        title: 'Payment successful',
                        message: 'Your $noun was confirmed successfully.',
                        buttonLabel: 'Back Home',
                        onPressed: _goHome,
                      );
                    },
                  )
                : _ResultContent(
                    icon: Icons.cancel_outlined,
                    iconColor: AppColors.error,
                    title: 'Payment failed',
                    message:
                        'The payment was cancelled or did not complete. Your card was not charged.',
                    buttonLabel: 'Back Home',
                    onPressed: _goHome,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ResultContent extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  const _ResultContent({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: iconColor),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  buttonLabel!,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
