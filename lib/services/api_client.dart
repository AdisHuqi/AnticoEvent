import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// API Client for backend communication
class ApiClient {
  static final String baseUrl = _resolveBaseUrl();
  static String? _authToken;

  static String _resolveBaseUrl() {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredBaseUrl.isNotEmpty) {
      return configuredBaseUrl;
    }

    if (kIsWeb) {
      final appHost = Uri.base.host;
      final apiHost = appHost.isEmpty ? '127.0.0.1' : appHost;
      return 'http://$apiHost:5000/api';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api';
    }

    return 'http://127.0.0.1:5000/api';
  }

  /// Set authentication token
  static void setToken(String token) {
    _authToken = token;
  }

  /// Clear authentication token
  static void clearToken() {
    _authToken = null;
  }

  /// Make GET request
  static Future<dynamic> get(String endpoint) async {
    try {
      final headers = _getHeaders();
      final url = Uri.parse('$baseUrl$endpoint');

      print('API GET Request: $url');

      final response = await http.get(url, headers: headers).timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Request timeout - server not responding'),
          );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      print('GET request error: $e');
      rethrow;
    }
  }

  /// Make POST request
  static Future<dynamic> post(String endpoint,
      {required Map<String, dynamic> body}) async {
    try {
      final headers = _getHeaders();
      final url = Uri.parse('$baseUrl$endpoint');

      print('API POST Request: $url');
      print('Headers: $headers');
      print('Body: $body');

      final response = await http
          .post(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Request timeout - server not responding'),
          );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      print('POST request error: $e');
      rethrow;
    }
  }

  /// Make PUT request
  static Future<dynamic> put(String endpoint,
      {required Map<String, dynamic> body}) async {
    try {
      final headers = _getHeaders();
      final url = Uri.parse('$baseUrl$endpoint');

      final response = await http
          .put(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Request timeout - server not responding'),
          );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('PUT request failed: $e');
    }
  }

  /// Make PATCH request
  static Future<dynamic> patch(String endpoint,
      {required Map<String, dynamic> body}) async {
    try {
      final headers = _getHeaders();
      final url = Uri.parse('$baseUrl$endpoint');

      final response = await http
          .patch(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Request timeout - server not responding'),
          );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('PATCH request failed: $e');
    }
  }

  /// Make DELETE request
  static Future<dynamic> delete(String endpoint) async {
    try {
      final headers = _getHeaders();
      final url = Uri.parse('$baseUrl$endpoint');

      final response = await http.delete(url, headers: headers).timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Request timeout - server not responding'),
          );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('DELETE request failed: $e');
    }
  }

  /// Get request headers
  static Map<String, String> _getHeaders() {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }

    return headers;
  }

  /// Handle HTTP response
  static dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    final body = response.body;

    if (statusCode >= 200 && statusCode < 300) {
      if (body.isEmpty) {
        return {};
      }
      return jsonDecode(body);
    } else if (statusCode == 401) {
      clearToken();
      throw Exception('Unauthorized - Please login again');
    } else if (statusCode == 404) {
      throw Exception('Resource not found');
    } else if (statusCode >= 500) {
      // Server error - try to get detailed message
      try {
        final errorBody = jsonDecode(body);
        final message = errorBody['message'] ??
            errorBody['error'] ??
            errorBody['details'] ??
            'Server error';
        throw Exception('Server error ($statusCode): $message');
      } catch (parseError) {
        // If JSON parsing fails, return raw body
        throw Exception('Server error ($statusCode): $body');
      }
    } else if (statusCode == 400 || statusCode == 422) {
      // Bad request or validation error
      try {
        final errorBody = jsonDecode(body);
        final message = errorBody['message'] ??
            errorBody['error'] ??
            errorBody['errors'] ??
            'Invalid request';
        throw Exception('Validation error: $message');
      } catch (parseError) {
        throw Exception('Request validation failed: $body');
      }
    } else {
      // Other errors
      try {
        final errorBody = jsonDecode(body);
        final message =
            errorBody['message'] ?? errorBody['error'] ?? 'Request failed';
        throw Exception('$message (Status: $statusCode)');
      } catch (parseError) {
        throw Exception('Request failed with status $statusCode: $body');
      }
    }
  }
}
