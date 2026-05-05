import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/auth_service_backend.dart';
import '../services/cart_service_backend.dart';

/// CartProvider - Manages shopping cart state globally
class CartProvider with ChangeNotifier {
  final List<CartItem> _cartItems = [];
  final _authService = AuthServiceBackend();

  /// Get all cart items
  List<CartItem> get cartItems => _cartItems;

  /// Get total number of items in cart
  int get cartItemCount {
    return _cartItems.fold<int>(0, (sum, item) => sum + item.quantity);
  }

  static const String _guestRestrictionMessage =
      'You must create an account or log in to perform this action.';

  bool get _useBackendCart =>
      _authService.currentUser != null &&
      _authService.authToken != null &&
      !_authService.isGuest;

  void _replaceItems(List<CartItem> items) {
    _cartItems
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  Future<void> loadCart() async {
    if (!_useBackendCart) {
      _replaceItems(const []);
      return;
    }

    final items = await CartServiceBackend.getCart();
    _replaceItems(items);
  }

  void resetLocal() {
    _replaceItems(const []);
  }

  /// Add product to cart
  Future<void> addToCart(Product product) async {
    if (_authService.isGuest) {
      throw Exception(_guestRestrictionMessage);
    }

    if (_useBackendCart) {
      final items = await CartServiceBackend.addItem(product.id);
      _replaceItems(items);
      return;
    }

    final existingIndex = _cartItems.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      // Increase quantity
      _cartItems[existingIndex] = _cartItems[existingIndex].copyWith(
        quantity: _cartItems[existingIndex].quantity + 1,
      );
    } else {
      // Add new item
      _cartItems.add(CartItem(product: product, quantity: 1));
    }

    notifyListeners();
  }

  /// Remove product from cart
  Future<void> removeFromCart(int index) async {
    if (_authService.isGuest) {
      throw Exception(_guestRestrictionMessage);
    }

    if (index >= 0 && index < _cartItems.length) {
      if (_useBackendCart) {
        final items =
            await CartServiceBackend.removeItem(_cartItems[index].product.id);
        _replaceItems(items);
        return;
      }

      _cartItems.removeAt(index);
      notifyListeners();
    }
  }

  /// Update cart item quantity
  Future<void> updateQuantity(int index, int newQuantity) async {
    if (_authService.isGuest) {
      throw Exception(_guestRestrictionMessage);
    }

    if (index < 0 || index >= _cartItems.length) {
      return;
    }

    if (_useBackendCart) {
      final items = await CartServiceBackend.updateItem(
        _cartItems[index].product.id,
        newQuantity,
      );
      _replaceItems(items);
      return;
    }

    if (newQuantity <= 0) {
      await removeFromCart(index);
    } else if (index >= 0 && index < _cartItems.length) {
      _cartItems[index] = _cartItems[index].copyWith(quantity: newQuantity);
      notifyListeners();
    }
  }

  /// Clear cart
  Future<void> clearCart() async {
    if (_authService.isGuest) {
      throw Exception(_guestRestrictionMessage);
    }

    if (_useBackendCart) {
      await CartServiceBackend.clearCart();
    }
    _replaceItems(const []);
  }

  /// Get cart subtotal
  double get cartSubtotal {
    return _cartItems.fold<double>(0, (sum, item) => sum + item.totalPrice);
  }
}
