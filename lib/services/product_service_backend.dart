import 'package:anticoplatform/models/product.dart';
import 'api_client.dart';

/// Product Service - Fetches products from backend
class ProductServiceBackend {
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

  static List<dynamic> _extractProducts(dynamic response) {
    if (response is Map && response['products'] is List) {
      return response['products'] as List<dynamic>;
    }
    if (response is List) {
      return response;
    }
    return const [];
  }

  /// Get all products
  static Future<List<Product>> getAllProducts() async {
    try {
      final response = await ApiClient.get('/products');
      final productsData = _extractProducts(response);
      return productsData
          .whereType<Map>()
          .map((product) => _parseProduct(Map<String, dynamic>.from(product)))
          .toList();
    } catch (e) {
      print('Warning: Could not fetch products: $e');
      return [];
    }
  }

  /// Get product by ID
  static Future<Product?> getProductById(String productId) async {
    try {
      final response = await ApiClient.get('/products/$productId');

      if (response['product'] != null) {
        return _parseProduct(response['product']);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch product: $e');
    }
  }

  /// Get products by category
  static Future<List<Product>> getProductsByCategory(String category) async {
    try {
      final response = await ApiClient.get('/products/category/$category');
      final productsData = _extractProducts(response);
      return productsData
          .whereType<Map>()
          .map((product) => _parseProduct(Map<String, dynamic>.from(product)))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch products: $e');
    }
  }

  /// Create product (Admin only)
  static Future<bool> createProduct({
    required String title,
    required String description,
    required double price,
    int? coinPrice,
    String? category,
    String? imageUrl,
    int? stock,
  }) async {
    try {
      final response = await ApiClient.post(
        '/products',
        body: {
          'title': title,
          'description': description,
          'price': price,
          'coin_price': coinPrice,
          'category': category,
          'image_url': imageUrl,
          'stock': stock,
        },
      );

      return response['productId'] != null;
    } catch (e) {
      print('Warning: Could not create product on backend: $e');
      // Return true to allow local creation even if backend fails
      return true;
    }
  }

  /// Update product (Admin only)
  static Future<bool> updateProduct({
    required String productId,
    required String title,
    required String description,
    required double price,
    int? coinPrice,
    String? category,
    String? imageUrl,
    int? stock,
  }) async {
    try {
      final response = await ApiClient.put(
        '/products/$productId',
        body: {
          'title': title,
          'description': description,
          'price': price,
          'coin_price': coinPrice,
          'category': category,
          'image_url': imageUrl,
          'stock': stock,
        },
      );

      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update product: $e');
    }
  }

  /// Delete product (Admin only)
  static Future<bool> deleteProduct(String productId) async {
    try {
      final response = await ApiClient.delete('/products/$productId');
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to delete product: $e');
    }
  }

  /// Parse product from JSON
  static Product _parseProduct(Map<String, dynamic> productData) {
    return Product(
      id: productData['id'].toString(),
      name: productData['title'] ?? productData['name'] ?? '',
      description: productData['description'] ?? '',
      price: _toDouble(productData['price']),
      category: productData['category'] ?? 'General',
      imageUrl: productData['image_url']?.toString(),
      stock: _toInt(productData['stock']),
      rating: _toDouble(productData['rating']),
    );
  }
}
