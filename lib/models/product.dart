/// Product model representing merchandise items in the shop
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  final String category;
  final int stock;
  final double rating;
  final List<Review> reviews;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    required this.category,
    required this.stock,
    this.rating = 0.0,
    this.reviews = const [],
  });

  /// Check if product is in stock
  bool get inStock => stock > 0;

  /// Copy with method for creating modified instances
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    String? category,
    int? stock,
    double? rating,
    List<Review>? reviews,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      rating: rating ?? this.rating,
      reviews: reviews ?? this.reviews,
    );
  }
}

/// Review model for product reviews
class Review {
  final String id;
  final String authorName;
  final int rating; // 1-5 stars
  final String text;
  final DateTime createdAt;
  final bool isAnonymous; // Whether review is posted anonymously

  Review({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.text,
    required this.createdAt,
    this.isAnonymous = false,
  });
}

/// CartItem model for shopping cart
class CartItem {
  final Product product;
  final int quantity;

  CartItem({
    required this.product,
    required this.quantity,
  });

  /// Calculate total price for this cart item
  double get totalPrice => product.price * quantity;

  /// Copy with method
  CartItem copyWith({
    Product? product,
    int? quantity,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}
