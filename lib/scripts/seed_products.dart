import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

void main() async {
  print('🌱 Seeding products to database...\n');

  const baseUrl = 'http://localhost:5000/api';
  final adminEmail = Platform.environment['ADMIN_EMAIL'];
  final adminPassword = Platform.environment['ADMIN_PASSWORD'];

  if (adminEmail == null || adminPassword == null) {
    print('Set ADMIN_EMAIL and ADMIN_PASSWORD before running this seed script.');
    return;
  }
  
  // Get admin token first
  print('🔐 Authenticating as admin...');
  String? adminToken;
  
  try {
    final loginResponse = await http.post(
      Uri.parse('$baseUrl/auth/admin/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': adminEmail,
        'password': adminPassword,
      }),
    );

    if (loginResponse.statusCode == 200) {
      final loginData = jsonDecode(loginResponse.body);
      adminToken = loginData['token'];
      print('✅ Admin authenticated successfully\n');
    } else {
      print('❌ Admin login failed: ${loginResponse.body}');
      return;
    }
  } catch (e) {
    print('❌ Error authenticating: $e');
    return;
  }

  final products = [
    {
      'title': 'AC/DC Hoodie',
      'description': 'Black hoodie featuring AC/DC classic logo. Perfect for any rock fan.',
      'price': 49.99,
      'category': 'Apparel',
      'image_url': 'assets/images/acdc.jpg',
      'stock': 150,
    },
    {
      'title': 'Astroworld Hoodie',
      'description': 'Official Astroworld hoodie — premium fleece, limited run.',
      'price': 59.99,
      'category': 'Apparel',
      'image_url': 'assets/images/astroworld.jpg',
      'stock': 120,
    },
    {
      'title': 'Plis',
      'description': 'Limited edition Plis accessory. Lightweight and durable.',
      'price': 14.99,
      'category': 'Accessories',
      'image_url': 'assets/images/plis.jpg',
      'stock': 400,
    },
    {
      'title': 'Limited Edition Vinyl Record',
      'description': 'Exclusive vinyl record signed by the artist. Collector\'s item.',
      'price': 89.99,
      'category': 'Music',
      'image_url': 'assets/images/vinly.jpg',
      'stock': 50,
    },
    {
      'title': 'World Cup Trophy Memorabilia',
      'description': 'Authentic-style World Cup trophy replica — great for collectors.',
      'price': 249.99,
      'category': 'Memorabilia',
      'image_url': 'assets/images/worldcup.jpg',
      'stock': 25,
    },
    {
      'title': 'Rafael Leão 1/1 Football Card',
      'description': 'One-of-one Rafael Leão trading card — ultra-rare collectible.',
      'price': 999.99,
      'category': 'Collectibles',
      'image_url': 'assets/images/leao.jpg',
      'stock': 1,
    },
  ];

  int successCount = 0;
  int failCount = 0;

  for (var product in products) {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $adminToken',
        },
        body: jsonEncode(product),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Added: ${product['title']} (ID: ${data['productId'] ?? data['id'] ?? 'N/A'})');
        successCount++;
      } else {
        print('❌ Failed: ${product['title']} - ${response.statusCode}');
        print('   Response: ${response.body}');
        failCount++;
      }
    } catch (e) {
      print('❌ Error adding ${product['title']}: $e');
      failCount++;
    }
  }

  print('\n📊 Summary:');
  print('   ✅ Successfully added: $successCount');
  print('   ❌ Failed: $failCount');
  print('   📦 Total: ${products.length}');
}
