import 'dart:convert';

import 'package:http/http.dart' as http;

class ERPNextClient {
  final String baseUrl;
  final String apiKey;
  final String apiSecret;
  final http.Client client;

  ERPNextClient({
    required this.baseUrl,
    required this.apiKey,
    required this.apiSecret,
    http.Client? client,
  }) : client = client ?? http.Client();

  Future<http.Response> createVendor(Map<String, dynamic> payload) {
    return _postJson('/api/resource/Vendor', payload);
  }

  Future<http.Response> createCustomer(Map<String, dynamic> payload) {
    return _postJson('/api/resource/Customer', payload);
  }

  Future<http.Response> createOrder(Map<String, dynamic> payload) {
    return _postJson('/api/resource/FruitOrder', payload);
  }

  Future<http.Response> uploadFile(Map<String, dynamic> payload) async {
    final fileName = payload['fileName'];
    final fileBase64 = payload['fileBase64'];
    final doctype = payload['doctype'];
    final docname = payload['docname'];
    final fieldname = payload['fieldname'];

    if (fileName is! String ||
        fileBase64 is! String ||
        doctype is! String ||
        docname is! String ||
        fieldname is! String) {
      throw ArgumentError('Invalid file upload payload');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${_normalizedBaseUrl()}/api/method/upload_file'),
    );
    request.headers.addAll(_authHeaders());
    request.fields
      ..['doctype'] = doctype
      ..['docname'] = docname
      ..['fieldname'] = fieldname;
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        base64Decode(fileBase64),
        filename: fileName,
      ),
    );

    final streamedResponse = await client.send(request);
    return http.Response.fromStream(streamedResponse);
  }

  Future<http.Response> _postJson(
    String path,
    Map<String, dynamic> payload,
  ) {
    return client.post(
      Uri.parse('${_normalizedBaseUrl()}$path'),
      headers: _headers(),
      body: jsonEncode(payload),
    );
  }

  Map<String, String> _headers() => {
        'Authorization': 'Token $apiKey:$apiSecret',
        'Content-Type': 'application/json',
      };

  Map<String, String> _authHeaders() => {
        'Authorization': 'Token $apiKey:$apiSecret',
      };

  String _normalizedBaseUrl() => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;
}
