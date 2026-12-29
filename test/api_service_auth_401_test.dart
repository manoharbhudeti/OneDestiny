import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:one_destiny_customer_app/core/services/api_service.dart';

void main() {
  test('Unauthenticated 401 from login parses server error message instead of session refresh error',
      () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'data': null,
          'message': 'Failed',
          'errors': ['Invalid email or password.'],
        }),
        401,
        headers: {'content-type': 'application/json'},
      );
    });

    final api = ApiService.withClient(mockClient);
    final res = await api.post<Map<String, dynamic>>(
      url: 'https://api.onedestiny.org/api/auth/login',
      body: {'email': 'client.demo@onedestiny.in', 'password': 'WrongPassword1'},
      requiresAuth: false,
    );

    expect(res.success, isFalse);
    expect(res.statusCode, 401);
    expect(res.errors, contains('Invalid email or password.'));
    expect(res.message, isNot('Could not refresh your session. Please try again.'));
  });

  test('Unauthenticated 401 with empty body returns clean invalid credentials message', () async {
    final mockClient = MockClient((request) async => http.Response('', 401));
    final api = ApiService.withClient(mockClient);

    final res = await api.post<Map<String, dynamic>>(
      url: 'https://api.onedestiny.org/api/auth/login',
      body: {'email': 'client.demo@onedestiny.in', 'password': 'WrongPassword1'},
      requiresAuth: false,
    );

    expect(res.success, isFalse);
    expect(res.statusCode, 401);
    expect(res.errors, contains('Invalid credentials. Please try again.'));
    expect(res.message, 'Unauthorized');
  });

  test('Authenticated 401 preserves session refresh failure handling', () async {
    final mockClient = MockClient((request) async {
      return http.Response('{"success":false,"message":"Unauthorized"}', 401);
    });
    final api = ApiService.withClient(mockClient);

    final res = await api.get<Map<String, dynamic>>(
      url: 'https://api.onedestiny.org/api/account/profile',
      requiresAuth: true,
    );

    expect(res.success, isFalse);
    expect(res.statusCode, 401);
    expect(res.errors, contains('Could not refresh your session. Please try again.'));
    expect(res.message, 'Session Refresh Failed');
  });
}
