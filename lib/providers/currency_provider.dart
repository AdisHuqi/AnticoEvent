import 'package:flutter/material.dart';

/// Provider to manage app-wide currency selection
class CurrencyProvider extends ChangeNotifier {
  static const List<String> AVAILABLE_CURRENCIES = ['USD', 'EUR', 'ALL'];
  
  String _selectedCurrency = 'ALL';

  String get selectedCurrency => _selectedCurrency;

  /// Set the selected currency and notify listeners
  void setSelectedCurrency(String currency) {
    if (AVAILABLE_CURRENCIES.contains(currency)) {
      _selectedCurrency = currency;
      notifyListeners();
    }
  }

  /// Get currency symbol for display
  static String getCurrencySymbol(String currency) {
    switch (currency) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'ALL':
      default:
        return 'ALL';
    }
  }

  /// Format price with currency symbol
  static String formatPrice(double price, String currency) {
    final symbol = getCurrencySymbol(currency);
    
    // For ALL (Albanian Lek), don't show decimals unless needed
    if (currency == 'ALL' && price == price.roundToDouble()) {
      return '${price.toStringAsFixed(0)} $symbol';
    }
    
    // For USD, show $ prefix
    if (currency == 'USD') {
      return '$symbol${price.toStringAsFixed(2)}';
    }
    
    // For EUR, show symbol suffix
    return '${price.toStringAsFixed(2)} $symbol';
  }
}
