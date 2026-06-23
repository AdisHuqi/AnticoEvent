import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

void main() async {
  print('🌱 Seeding auctions to database...\n');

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

  final auctions = [
    {
      'title': 'Cole Palmer Signed Boots',
      'description': 'Authentic signed football boots worn and signed by Cole Palmer. A rare collector\'s item for football enthusiasts.',
      'image_url': 'assets/images/colepalmer.jpg',
      'starting_price': 5000.0,
      'product_id': 1,
      'start_date': '2026-01-24 23:00:00',
      'end_date': '2026-01-28 04:00:00',
      'category': 'Sports Memorabilia',
    },
    {
      'title': 'Coyote Cafe Book - Mark Miller',
      'description': 'Signed vintage Coyote Cafe book by Mark Miller. Classic collectible from the iconic cafe with original signature.',
      'image_url': 'assets/images/markmiller.jpg',
      'starting_price': 800.0,
      'product_id': 1,
      'start_date': '2026-01-21 22:00:00',
      'end_date': '2026-01-24 01:00:00',
      'category': 'Books & Memorabilia',
    },
    {
      'title': 'Oliver Tree Art Card CD',
      'description': 'Limited edition CD with original artwork design. Signed by the artist. Only 5 copies exist worldwide.',
      'image_url': 'assets/images/tree.jpg',
      'starting_price': 400.0,
      'product_id': 1,
      'start_date': '2026-01-21 22:00:00',
      'end_date': '2026-01-26 10:00:00',
      'category': 'Music Collectibles',
    },
    {
      'title': 'Super Bowl LIX Official Ball',
      'description': 'Official game ball from Super Bowl LIX championship match. Authenticated and certified by the NFL.',
      'image_url': 'assets/images/ball.jpg',
      'starting_price': 990.0,
      'product_id': 1,
      'start_date': '2026-01-21 22:00:00',
      'end_date': '2026-01-27 00:00:00',
      'category': 'Sports Memorabilia',
    },
  ];

  int successCount = 0;
  int failCount = 0;

  for (var auction in auctions) {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auctions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $adminToken',
        },
        body: jsonEncode(auction),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Added: ${auction['title']} (ID: ${data['auctionId'] ?? data['id'] ?? 'N/A'})');
        successCount++;
      } else {
        print('❌ Failed: ${auction['title']} - ${response.statusCode}');
        print('   Response: ${response.body}');
        failCount++;
      }
    } catch (e) {
      print('❌ Error adding ${auction['title']}: $e');
      failCount++;
    }
  }

  print('\n📊 Summary:');
  print('   ✅ Successfully added: $successCount');
  print('   ❌ Failed: $failCount');
  print('   📦 Total: ${auctions.length}');
}
