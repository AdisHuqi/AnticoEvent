import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class GuestActionGuard {
  static const String message =
      'You must create an account or log in to perform this action.';

  static void showRestriction(
    BuildContext context, {
    bool navigateToLogin = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
