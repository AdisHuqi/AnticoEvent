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

class TicketPaymentSection extends StatelessWidget {
  final String paymentMethod;
  final ValueChanged<String> onChanged;
  final bool enabled;

  const TicketPaymentSection({
    super.key,
    required this.paymentMethod,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Method',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.orange10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.orange20),
          ),
          child: Row(
            children: [
              _PaymentTab(
                label: 'Card',
                icon: Icons.credit_card,
                selected: paymentMethod == 'card',
                enabled: enabled,
                onTap: () => onChanged('card'),
              ),
              const SizedBox(width: 6),
              _PaymentTab(
                label: 'PayPal',
                icon: Icons.account_balance_wallet_outlined,
                selected: paymentMethod == 'paypal',
                enabled: enabled,
                onTap: () => onChanged('paypal'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: paymentMethod == 'paypal'
              ? const _PayPalPaymentFields()
              : const _CardPaymentFields(),
        ),
      ],
    );
  }
}

class _PaymentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _PaymentTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: selected ? AppColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: selected ? Border.all(color: AppColors.orange20) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? AppColors.primaryOrange
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.primaryOrange
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardPaymentFields extends StatelessWidget {
  const _CardPaymentFields();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('card-payment-fields'),
      children: const [
        _PaymentTextField(
          label: 'Cardholder name',
          icon: Icons.person_outline,
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: 10),
        _PaymentTextField(
          label: 'Card number',
          hintText: '1234 5678 9012 3456',
          icon: Icons.credit_card,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _PaymentTextField(
                label: 'MM/YY',
                icon: Icons.calendar_today_outlined,
                keyboardType: TextInputType.datetime,
                textInputAction: TextInputAction.next,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _PaymentTextField(
                label: 'CVC',
                icon: Icons.lock_outline,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PayPalPaymentFields extends StatelessWidget {
  const _PayPalPaymentFields();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('paypal-payment-fields'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _PaymentTextField(
          label: 'PayPal email',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        SizedBox(height: 8),
        Text(
          'You will be redirected to PayPal after confirming payment.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _PaymentTextField extends StatelessWidget {
  final String label;
  final String? hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  const _PaymentTextField({
    required this.label,
    this.hintText,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.orange20),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryOrange),
        ),
      ),
    );
  }
}

class TicketPaymentSuccessDialog extends StatelessWidget {
  final String title;
  final String amount;
  final String paymentMethod;

  const TicketPaymentSuccessDialog({
    super.key,
    required this.title,
    required this.amount,
    required this.paymentMethod,
  });

  @override
  Widget build(BuildContext context) {
    final methodLabel = paymentMethod == 'paypal' ? 'PayPal' : 'card';

    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: AppColors.success,
              size: 44,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Payment Successful',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$title is booked. Your $methodLabel payment of $amount was confirmed.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
