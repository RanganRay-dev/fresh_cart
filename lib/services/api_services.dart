import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';

class ERPNextApiService {
  final String baseUrl;
  final http.Client client;
  final Future<String?> Function() idTokenProvider;

  ERPNextApiService({
    String? baseUrl,
    http.Client? client,
    Future<String?> Function()? idTokenProvider,
  })  : baseUrl = baseUrl ?? const String.fromEnvironment('BACKEND_BASE_URL'),
        client = client ?? http.Client(),
        idTokenProvider = idTokenProvider ??
            (() async {
              final user = FirebaseAuth.instance.currentUser;
              if (user == null) return null;
              return user.getIdToken();
            });

  Future<Map<String, String>> _getAuthHeaders() async {
    if (baseUrl.isEmpty) {
      throw StateError('BACKEND_BASE_URL is not configured');
    }

    final idToken = await idTokenProvider();
    if (idToken == null) {
      throw StateError('User is not authenticated');
    }

    return {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
    };
  }

  Future<void> createVendor({
    required String name,
    required String email,
    required String phone,
  }) async {
    final headers = await _getAuthHeaders();
    final response = await client.post(
      Uri.parse('$baseUrl/api/vendors'),
      headers: headers,
      body: jsonEncode({
        'vendor_name': name,
        'email': email,
        'mobile': phone,
        'verified': 1,
      }),
    );

    _ensureSuccess(response, 'Failed to create vendor');
  }

  // Create a Customer (Vendor Profile)
  Future<void> createCustomer(Map<String, dynamic> profileData) async {
    final headers = await _getAuthHeaders();
    final response = await client.post(
      Uri.parse('$baseUrl/api/customers'),
      headers: headers,
      body: jsonEncode({
        'customer_name':
            '${profileData['firstName']} ${profileData['lastName']}',
        'customer_type': 'Individual',
        'mobile_no': profileData['mobileNumber'],
        'email_id': profileData['email'],
        'dob': profileData['dob'],
        'aadhaar_number': profileData['aadhaarNumber'],
        'emergency_number': profileData['emergencyNumber'],
      }),
    );

    _ensureSuccess(response, 'Failed to create customer');
  }

  // Upload a file (e.g., profile photo, Aadhaar, Voter ID)
  Future<void> uploadFile(File file, String fileName, String doctype,
      String docname, String fieldname) async {
    final headers = await _getAuthHeaders();
    final response = await client.post(
      Uri.parse('$baseUrl/api/files'),
      headers: headers,
      body: jsonEncode({
        'fileName': fileName,
        'fileBase64': base64Encode(await file.readAsBytes()),
        'doctype': doctype,
        'docname': docname,
        'fieldname': fieldname,
      }),
    );

    _ensureSuccess(response, 'File upload failed');
  }

  // Create a FruitOrder
  Future<void> createFruitOrder({
    required String customer,
    required List<Map<String, dynamic>> items,
    String? orderDate,
  }) async {
    final headers = await _getAuthHeaders();
    final response = await client.post(
      Uri.parse('$baseUrl/api/orders'),
      headers: headers,
      body: jsonEncode({
        'customer': customer,
        'order_date':
            orderDate ?? DateTime.now().toIso8601String().split('T')[0],
        'items': items
            .map((item) => {
                  'item_code': item['itemCode'],
                  'quantity': item['quantity'],
                  'rate': item['rate'],
                })
            .toList(),
      }),
    );

    _ensureSuccess(response, 'Failed to create FruitOrder');
  }

  void _ensureSuccess(http.Response response, String message) {
    if (response.statusCode != 200 && response.statusCode != 201) {
      String details = 'Unknown error';
      try {
        details = jsonDecode(response.body)['message']?.toString() ?? details;
      } on FormatException {
        details = response.body;
      }
      throw Exception('$message (${response.statusCode}): $details');
    }
  }
}
