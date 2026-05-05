/// Currency conversion and formatting utilities
class CurrencyFormatter {
  // Fixed conversion rate: 1 USD = 1 EUR (1:1)
  static const double usdToEurRate = 1.0;

  /// Convert USD to EUR
  static double convertToEur(double usdAmount) {
    return usdAmount * usdToEurRate;
  }

  /// Format price in EUR (€)
  static String formatEur(double priceInUsd) {
    final eurAmount = convertToEur(priceInUsd);
    if (eurAmount == eurAmount.roundToDouble()) {
      return '€${eurAmount.toStringAsFixed(0)}';
    }
    return '€${eurAmount.toStringAsFixed(2)}';
  }

  /// Format price in EUR with no decimals
  static String formatEurNoDecimals(double priceInUsd) {
    final eurAmount = convertToEur(priceInUsd);
    return '€${eurAmount.toStringAsFixed(0)}';
  }

  /// Format price in EUR with 2 decimals
  static String formatEur2Decimals(double priceInUsd) {
    final eurAmount = convertToEur(priceInUsd);
    return '€${eurAmount.toStringAsFixed(2)}';
  }

  /// Format price in EUR (per seat/unit)
  static String formatEurPerUnit(double priceInUsd) {
    final eurAmount = convertToEur(priceInUsd);
    return '€${eurAmount.toStringAsFixed(2)}/seat';
  }
}
