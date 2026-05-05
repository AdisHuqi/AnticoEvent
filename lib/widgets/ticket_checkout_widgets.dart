import 'package:flutter/material.dart';

import '../models/reward.dart';
import '../theme/app_colors.dart';

class TicketCheckoutOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String groupValue;
  final String value;
  final ValueChanged<String>? onChanged;

  const TicketCheckoutOptionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.groupValue,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = groupValue == value;
    final enabled = onChanged != null;
    final color = enabled ? AppColors.textPrimary : AppColors.textMuted;

    return GestureDetector(
      onTap: enabled ? () => onChanged!(value) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orange10 : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryOrange : AppColors.orange20,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppColors.primaryOrange : color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: enabled
                          ? AppColors.textSecondary
                          : AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: enabled
                  ? (newValue) {
                      if (newValue != null) {
                        onChanged!(newValue);
                      }
                    }
                  : null,
              activeColor: AppColors.primaryOrange,
            ),
          ],
        ),
      ),
    );
  }
}

class TicketRewardSelectionTile extends StatelessWidget {
  final Reward reward;
  final bool selected;
  final String groupValue;
  final String subtitle;
  final VoidCallback? onTap;

  const TicketRewardSelectionTile({
    super.key,
    required this.reward,
    required this.selected,
    required this.groupValue,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orange10 : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryOrange : AppColors.orange20,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.card_giftcard,
              color:
                  selected ? AppColors.primaryOrange : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Radio<String>(
              value: reward.id,
              groupValue: groupValue,
              onChanged: onTap == null ? null : (_) => onTap!(),
              activeColor: AppColors.primaryOrange,
            ),
          ],
        ),
      ),
    );
  }
}

class TicketSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isStrong;
  final Color? valueColor;

  const TicketSummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.isStrong = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: isStrong ? AppColors.textPrimary : AppColors.textSecondary,
      fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
      fontSize: isStrong ? 16 : 14,
    );

    final valueStyle = TextStyle(
      color: valueColor ??
          (isStrong ? AppColors.textPrimary : AppColors.textSecondary),
      fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
      fontSize: isStrong ? 16 : 14,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: labelStyle),
        Text(value, style: valueStyle),
      ],
    );
  }
}
