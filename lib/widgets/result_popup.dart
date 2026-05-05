import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ResultPopup extends StatelessWidget {
  final String reward;
  final bool isGuest;

  const ResultPopup({
    super.key,
    required this.reward,
    required this.isGuest,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.orange10,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.orange20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryOrange),
            const SizedBox(height: 16),
            Text(
              reward,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (isGuest)
              Column(
                children: const [
                  Text("Sign in for better rewards",
                      style: TextStyle(color: AppColors.textSecondary)),
                  SizedBox(height: 8),
                  Text("You can spin again tomorrow",
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              )
            else
              const Text("Reward added to your account",
                  style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Continue"),
            ),
          ],
        ),
      ),
    );
  }
}
