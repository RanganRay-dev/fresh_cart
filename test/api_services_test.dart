import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_vendor_app/services/api_services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('createVendor sends authenticated vendor data', () async {
    late http.Request capturedRequest;
    final service = ERPNextApiService(
      baseUrl: 'https://backend.test',
      idTokenProvider: () async => 'firebase-token',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response('{}', 201);
      }),
    );

    await service.createVendor(
      name: 'Asha Kumar',
      email: 'asha@example.com',
      phone: '+919876543210',
    );

    expect(capturedRequest.url.toString(), 'https://backend.test/api/vendors');
    expect(capturedRequest.headers['authorization'], 'Bearer firebase-token');
    expect(jsonDecode(capturedRequest.body), {
      'vendor_name': 'Asha Kumar',
      'email': 'asha@example.com',
      'mobile': '+919876543210',
      'verified': 1,
    });
  });

  test('createCustomer sends an authenticated backend request', () async {
    late http.Request capturedRequest;
    final service = ERPNextApiService(
      baseUrl: 'https://backend.test',
      idTokenProvider: () async => 'firebase-token',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response('{}', 201);
      }),
    );

    await service.createCustomer({
      'firstName': 'Asha',
      'lastName': 'Kumar',
      'mobileNumber': '+919876543210',
      'email': 'asha@example.com',
      'dob': '1990-01-01',
      'aadhaarNumber': '123456789012',
      'emergencyNumber': '+919876543211',
    });

    expect(
        capturedRequest.url.toString(), 'https://backend.test/api/customers');
    expect(capturedRequest.headers['authorization'], 'Bearer firebase-token');
    expect(jsonDecode(capturedRequest.body), {
      'customer_name': 'Asha Kumar',
      'customer_type': 'Individual',
      'mobile_no': '+919876543210',
      'email_id': 'asha@example.com',
      'dob': '1990-01-01',
      'aadhaar_number': '123456789012',
      'emergency_number': '+919876543211',
    });
  });

  test('createFruitOrder maps item fields to ERPNext names', () async {
    late http.Request capturedRequest;
    final service = ERPNextApiService(
      baseUrl: 'https://backend.test',
      idTokenProvider: () async => 'firebase-token',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response('{}', 200);
      }),
    );

    await service.createFruitOrder(
      customer: 'asha@example.com',
      orderDate: '2026-12-28',
      items: [
        {'itemCode': 'APPLE', 'quantity': 2.0, 'rate': 50.0},
      ],
    );

    expect(jsonDecode(capturedRequest.body), {
      'customer': 'asha@example.com',
      'order_date': '2026-12-28',
      'items': [
        {'item_code': 'APPLE', 'quantity': 2.0, 'rate': 50.0},
      ],
    });
  });

  test('rejects requests when no Firebase token is available', () async {
    final service = ERPNextApiService(
      baseUrl: 'https://backend.test',
      idTokenProvider: () async => null,
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(
      () => service.createCustomer({}),
      throwsA(isA<StateError>()),
    );
  });

  test('surfaces backend errors', () async {
    final service = ERPNextApiService(
      baseUrl: 'https://backend.test',
      idTokenProvider: () async => 'firebase-token',
      client: MockClient(
        (_) async => http.Response(
          '{"message":"Customer already exists"}',
          409,
        ),
      ),
    );

    expect(
      () => service.createCustomer({}),
      throwsA(
        predicate(
          (error) => error.toString().contains('Customer already exists'),
        ),
      ),
    );
  });
}
