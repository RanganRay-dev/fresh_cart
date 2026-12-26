import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';

class ERPNextApiService {
  static String baseUrl = dotenv.env['ERP_API_URL'] ?? 'https://fruit-site.erpnext.com';
  final storage = const FlutterSecureStorage();

  // Get authentication headers
  Future<Map<String, String>> _getAuthHeaders() async {
    final apiKey = await storage.read(key: 'erpnext_api_key') ?? dotenv.env['ERP_API_KEY'] ?? '';
    final apiSecret = await storage.read(key: 'erpnext_api_secret') ?? dotenv.env['ERP_API_SECRET'] ?? '';
    if (apiKey.isEmpty || apiSecret.isEmpty) {
      throw Exception('API key or secret not found in secure storage or .env');
    }
    return {
      'Authorization': 'Token $apiKey:$apiSecret',
      'Content-Type': 'application/json',
    };
  }

  // Login to ERPNext
  Future<void> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/method/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usr': email, 'pwd': password}),
    );

    if (response.statusCode != 200) {
      throw Exception('Login failed: ${jsonDecode(response.body)['message'] ?? 'Unknown error'}');
    }
  }

  // Create a Customer (Vendor Profile)
  Future<void> createCustomer(Map<String, dynamic> profileData) async {
    final headers = await _getAuthHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/api/resource/Customer'),
      headers: headers,
      body: jsonEncode({
        'customer_name': '${profileData['firstName']} ${profileData['lastName']}',
        'customer_type': 'Individual',
        'mobile_no': profileData['mobileNumber'],
        'email_id': profileData['email'],
        'dob': profileData['dob'],
        'aadhaar_number': profileData['aadhaarNumber'],
        'emergency_number': profileData['emergencyNumber'],
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create customer: ${jsonDecode(response.body)['message'] ?? 'Unknown error'}');
    }
  }

  // Upload a file (e.g., profile photo, Aadhaar, Voter ID)
  Future<void> uploadFile(File file, String fileName, String doctype, String docname, String fieldname) async {
    final headers = await _getAuthHeaders();
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/method/upload_file'),
    );
    request.headers.addAll(headers);
    request.fields['doctype'] = doctype;
    request.fields['docname'] = docname;
    request.fields['fieldname'] = fieldname;
    request.files.add(await http.MultipartFile.fromPath('file', file.path, filename: fileName));

    final response = await request.send();
    if (response.statusCode != 200) {
      throw Exception('File upload failed: ${await response.stream.bytesToString()}');
    }
  }

  // Create a FruitOrder
  Future<void> createFruitOrder({
    required String customer,
    required List<Map<String, dynamic>> items,
    String? orderDate,
  }) async {
    final headers = await _getAuthHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/api/resource/FruitOrder'),
      headers: headers,
      body: jsonEncode({
        'customer': customer,
        'order_date': orderDate ?? DateTime.now().toIso8601String().split('T')[0],
        'items': items.map((item) => {
              'item_code': item['itemCode'],
              'quantity': item['quantity'],
              'rate': item['rate'],
            }).toList(),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create FruitOrder: ${jsonDecode(response.body)['message'] ?? 'Unknown error'}');
    }
  }
}