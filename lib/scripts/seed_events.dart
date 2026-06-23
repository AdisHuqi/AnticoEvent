import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

void main() async {
  print('🌱 Seeding events to database...\n');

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

  final events = [
    {
      'title': 'Captain America: Brave New World',
      'description': 'Join us for an action-packed evening featuring the latest Captain America adventure. Experience stunning visuals and thrilling moments with fellow fans.',
      'event_type': 'cinema',
      'start_date': '2026-02-15 20:00:00',
      'end_date': '2026-02-15 23:00:00',
      'location': 'Metropolitan Theater, New York, NY',
      'image_url': 'assets/images/Selection.jpg',
      'total_seats': 500,
      'price_per_seat': 18.00,
    },
    {
      'title': 'Travis Scott: Coachella Valley Music Festival',
      'description': 'Experience an unforgettable weekend of music featuring world-class artists. Two days of non-stop entertainment in the desert.',
      'event_type': 'festival',
      'start_date': '2026-04-11 18:00:00',
      'end_date': '2026-04-12 23:00:00',
      'location': 'Coachella Valley, California',
      'image_url': 'assets/images/travisScott.jpg',
      'total_seats': 10000,
      'price_per_seat': 85.00,
    },
    {
      'title': 'Color Day Festival 2026',
      'description': 'A vibrant celebration of colors! Paint the town with us in this unique festival experience. Bring your friends and create lasting memories.',
      'event_type': 'festival',
      'start_date': '2026-03-22 15:00:00',
      'end_date': '2026-03-22 22:00:00',
      'location': 'Central Park, New York',
      'image_url': 'assets/images/ColorDay.jpg',
      'total_seats': 5000,
      'price_per_seat': 25.00,
    },
    {
      'title': 'UEFA Champions League Final',
      'description': 'Experience the pinnacle of European football. Watch the best teams compete for the coveted trophy.',
      'event_type': 'sports',
      'start_date': '2026-06-10 21:00:00',
      'end_date': '2026-06-10 23:30:00',
      'location': 'Estadio da Luz, Lisbon',
      'image_url': 'assets/images/UCL.jpg',
      'total_seats': 65000,
      'price_per_seat': 100.00,
    },
    {
      'title': 'Tech Summit 2026 Conference',
      'description': 'Join industry leaders and innovators for discussions on the future of technology. Interactive workshops and networking opportunities.',
      'event_type': 'festival',
      'start_date': '2026-05-01 09:00:00',
      'end_date': '2026-05-02 17:00:00',
      'location': 'San Francisco Convention Center',
      'image_url': 'assets/images/techsummit.jpg',
      'total_seats': 2000,
      'price_per_seat': 199.00,
    },
    {
      'title': 'Cinematic Experiences: The Matrix',
      'description': 'Experience the iconic sci-fi thriller on the big screen. A classic that defined a generation.',
      'event_type': 'cinema',
      'start_date': '2026-03-28 19:30:00',
      'end_date': '2026-03-28 21:45:00',
      'location': 'Cineplex, London',
      'image_url': 'assets/images/matrix.jpg',
      'total_seats': 300,
      'price_per_seat': 16.00,
    },
  ];

  int successCount = 0;
  int failCount = 0;

  for (var event in events) {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/events'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $adminToken',
        },
        body: jsonEncode(event),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Added: ${event['title']} (ID: ${data['eventId'] ?? data['id'] ?? 'N/A'})');
        successCount++;
      } else {
        print('❌ Failed: ${event['title']} - ${response.statusCode}');
        print('   Response: ${response.body}');
        failCount++;
      }
    } catch (e) {
      print('❌ Error adding ${event['title']}: $e');
      failCount++;
    }
  }

  print('\n📊 Summary:');
  print('   ✅ Successfully added: $successCount');
  print('   ❌ Failed: $failCount');
  print('   📦 Total: ${events.length}');
}
