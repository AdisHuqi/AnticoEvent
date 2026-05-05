import '../models/product.dart';
import 'api_client.dart';

class CartServiceBackend {
  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<CartItem> _mapCartItems(List<dynamic> rawItems) {
    return rawItems
        .whereType<Map>()
        .map((raw) {
          final item = Map<String, dynamic>.from(raw);
          final product = Product(
            id: item['id']?.toString() ?? item['product_id']?.toString() ?? '',
            name: item['title']?.toString() ?? '',
            description: item['description']?.toString() ?? '',
            price: _toDouble(item['price']),
            imageUrl: item['image_url']?.toString(),
            category: item['category']?.toString() ?? '',
            stock: _toInt(item['stock']),
          );

          return CartItem(
            product: product,
            quantity: _toInt(item['quantity']) == 0 ? 1 : _toInt(item['quantity']),
          );
        })
        .where((item) => item.product.id.isNotEmpty)
        .toList();
  }

  static Future<List<CartItem>> getCart() async {
    final response = await ApiClient.get('/cart');
    return _mapCartItems(response['items'] as List? ?? const []);
  }

  static Future<List<CartItem>> addItem(String productId, {int quantity = 1}) async {
    final response = await ApiClient.post(
      '/cart/items',
      body: {
        'product_id': productId,
        'quantity': quantity,
      },
    );
    return _mapCartItems(response['items'] as List? ?? const []);
  }

  static Future<List<CartItem>> updateItem(String productId, int quantity) async {
    final response = await ApiClient.put(
      '/cart/items/$productId',
      body: {'quantity': quantity},
    );
    return _mapCartItems(response['items'] as List? ?? const []);
  }

  static Future<List<CartItem>> removeItem(String productId) async {
    final response = await ApiClient.delete('/cart/items/$productId');
    return _mapCartItems(response['items'] as List? ?? const []);
  }

  static Future<void> clearCart() async {
    await ApiClient.delete('/cart/clear');
  }
}
