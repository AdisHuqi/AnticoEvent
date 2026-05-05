import 'package:flutter/foundation.dart';

class CoinProvider extends ChangeNotifier {
  static final CoinProvider _instance = CoinProvider._internal();
  
  int _totalCoins = 0;

  CoinProvider._internal();

  factory CoinProvider() {
    return _instance;
  }

  int get totalCoins => _totalCoins;
  bool get initialized => true;

  Future<void> initialize() async {}

  // Add coins
  Future<void> addCoins(int amount) async {
    _totalCoins += amount;
    notifyListeners();
  }

  // Deduct coins for redemption
  Future<bool> redeemCoins(int amount) async {
    if (_totalCoins >= amount) {
      _totalCoins -= amount;
      notifyListeners();
      return true;
    }
    return false;
  }

  // Sync coins from backend (updates local storage and notifies listeners)
  Future<void> syncCoinsFromBackend(int backendCoins) async {
    _totalCoins = backendCoins;
    notifyListeners();
  }

  Future<void> reset() async {
    _totalCoins = 0;
    notifyListeners();
  }

  @deprecated
  void loadCoins(int savedCoins, DateTime? lastSpin) {
    _totalCoins = savedCoins;
    notifyListeners();
  }
}
