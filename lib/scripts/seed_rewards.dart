import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

void main() async {
  print('🌱 Seeding rewards to database...\n');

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

  final rewards = [
    {
      'title': 'Profile Sticker',
      'description': 'Exclusive sticker for your profile - Free!',
      'coins_required': 0,
      'image_url': 'assets/images/sticker.jpg',
      'discount_percent': 0,
    },
    {
      'title': '10% Discount on All Products',
      'description': 'Get 10% off on any product purchase in the shop',
      'coins_required': 100,
      'image_url': 'assets/images/discount10.jpg',
      'discount_percent': 10,
    },
    {
      'title': '15% Discount on Event Tickets',
      'description': 'Get 15% off on any event ticket purchase',
      'coins_required': 150,
      'image_url': 'assets/images/discount_tickets.jpg',
      'discount_percent': 15,
    },
    {
      'title': '20% Discount on All Products',
      'description': 'Get 20% off on any product purchase in the shop',
      'coins_required': 200,
      'image_url': 'assets/images/discount20.jpg',
      'discount_percent': 20,
    },
    {
      'title': '1 Free Ticket - Music Festival',
      'description': 'Redeem for 1 free ticket to any music festival event',
      'coins_required': 300,
      'image_url': 'assets/images/festival_ticket.jpg',
    },
    {
      'title': 'Mystery Box',
      'description': 'Surprise reward! Could be a discount or exclusive voucher',
      'coins_required': 250,
      'image_url': 'assets/images/mystery.jpg',
    },
    {
      'title': '35% Discount on All Products',
      'description': 'Get 35% off on any product purchase in the shop',
      'coins_required': 400,
      'image_url': 'assets/images/discount35.jpg',
      'discount_percent': 35,
    },
    {
      'title': 'Premium Discount Voucher',
      'description': '50% off your next purchase - single use',
      'coins_required': 500,
      'image_url': 'assets/images/premium_voucher.jpg',
      'discount_percent': 50,
    },
    {
      'title': 'Triple Mystery Box',
      'description': '3 mystery rewards for maximum surprise and value',
      'coins_required': 600,
      'image_url': 'assets/images/mystery_triple.jpg',
    },
  ];

  int successCount = 0;
  int failCount = 0;

  for (var reward in rewards) {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rewards'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $adminToken',
        },
        body: jsonEncode(reward),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Added: ${reward['title']} (ID: ${data['rewardId'] ?? data['id'] ?? 'N/A'})');
        successCount++;
      } else {
        print('❌ Failed: ${reward['title']} - ${response.statusCode}');
        print('   Response: ${response.body}');
        failCount++;
      }
    } catch (e) {
      print('❌ Error adding ${reward['title']}: $e');
      failCount++;
    }
  }

  print('\n📊 Summary:');
  print('   ✅ Successfully added: $successCount');
  print('   ❌ Failed: $failCount');
  print('   📦 Total: ${rewards.length}');
}
