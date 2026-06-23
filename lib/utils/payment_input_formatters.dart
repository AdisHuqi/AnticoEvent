import 'package:flutter/services.dart';

String paymentDigitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

class CardNumberInputFormatter extends TextInputFormatter {
  const CardNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = paymentDigitsOnly(newValue.text);
    final limited = digits.length > 16 ? digits.substring(0, 16) : digits;
    final buffer = StringBuffer();

    for (var i = 0; i < limited.length; i += 1) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(limited[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class ExpiryDateInputFormatter extends TextInputFormatter {
  const ExpiryDateInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = paymentDigitsOnly(newValue.text);
    final limited = digits.length > 4 ? digits.substring(0, 4) : digits;
    final formatted = limited.length > 2
        ? '${limited.substring(0, 2)}/${limited.substring(2)}'
        : limited;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class FixedLengthDigitsInputFormatter extends TextInputFormatter {
  final int maxLength;

  const FixedLengthDigitsInputFormatter(this.maxLength);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = paymentDigitsOnly(newValue.text);
    final limited =
        digits.length > maxLength ? digits.substring(0, maxLength) : digits;

    return TextEditingValue(
      text: limited,
      selection: TextSelection.collapsed(offset: limited.length),
    );
  }
}

bool isValidCardNumber(String value) => paymentDigitsOnly(value).length == 16;

bool isValidCvc(String value) {
  final digits = paymentDigitsOnly(value);
  return digits.length == 3 || digits.length == 4;
}

bool isValidExpiryDate(String value) {
  final digits = paymentDigitsOnly(value);
  if (digits.length != 4) return false;

  final month = int.tryParse(digits.substring(0, 2));
  final year = int.tryParse(digits.substring(2, 4));
  if (month == null || year == null || month < 1 || month > 12) {
    return false;
  }

  final now = DateTime.now();
  final fullYear = 2000 + year;
  final expiryMonthEnd = DateTime(fullYear, month + 1, 0);
  return !expiryMonthEnd.isBefore(DateTime(now.year, now.month, 1));
}
