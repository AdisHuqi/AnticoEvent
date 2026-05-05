import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final Widget fallback;

  const AppImage({
    super.key,
    required this.imageUrl,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  bool get _hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  bool get _isNetworkImage {
    final value = imageUrl?.trim().toLowerCase() ?? '';
    return value.startsWith('http://') || value.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasImage) {
      return fallback;
    }

    if (_isNetworkImage) {
      return Image.network(
        imageUrl!,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    return Image.asset(
      imageUrl!,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

class AppImagePlaceholder extends StatelessWidget {
  final IconData icon;
  final double iconSize;

  const AppImagePlaceholder({
    super.key,
    required this.icon,
    this.iconSize = 56,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryOrange, AppColors.primaryOrange],
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: iconSize,
          color: AppColors.orange20,
        ),
      ),
    );
  }
}
