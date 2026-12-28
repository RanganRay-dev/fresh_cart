import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'erpnext_client.dart';
import 'firebase_token_verifier.dart';

class BackendRouter {
  final FirebaseTokenVerifier tokenVerifier;
  final ERPNextClient erpNextClient;
  final Set<String> allowedOrigins;
  final int maxRequestBytes;

  BackendRouter({
    required this.tokenVerifier,
    required this.erpNextClient,
    required this.allowedOrigins,
    required this.maxRequestBytes,
  });

  Handler get handler {
    final router = Router()
      ..post('/api/vendors', _authenticated(_createVendor))
      ..post('/api/customers', _authenticated(_createCustomer))
      ..post('/api/orders', _authenticated(_createOrder))
      ..post('/api/files', _authenticated(_uploadFile))
      ..get('/health', _health);

    return _withCors(router.call);
  }

  Future<Response> _health(Request request) async {
    return Response.ok(jsonEncode({'status': 'ok'}), headers: _jsonHeaders);
  }

  Handler _authenticated(Future<Response> Function(Request) handler) {
    return (Request request) async {
      final authorization = request.headers['authorization'];
      if (authorization == null || !authorization.startsWith('Bearer ')) {
        return _error(401, 'Missing or invalid Authorization header');
      }

      try {
        await tokenVerifier.verify(authorization.substring(7));
      } on FirebaseTokenException catch (error) {
        return _error(401, error.message);
      } catch (_) {
        return _error(503, 'Unable to validate Firebase token');
      }

      return handler(request);
    };
  }

  Future<Response> _createVendor(Request request) async {
    return _forwardJson(request, erpNextClient.createVendor);
  }

  Future<Response> _createCustomer(Request request) async {
    return _forwardJson(request, erpNextClient.createCustomer);
  }

  Future<Response> _createOrder(Request request) async {
    return _forwardJson(request, erpNextClient.createOrder);
  }

  Future<Response> _uploadFile(Request request) async {
    try {
      final payload = await _readJson(request);
      final response = await erpNextClient.uploadFile(payload);
      return _fromERPNext(response);
    } on FormatException {
      return _error(400, 'Request body must be valid JSON');
    } on ArgumentError catch (error) {
      return _error(400, error.message?.toString() ?? 'Invalid upload payload');
    } on PayloadTooLargeException {
      return _error(413, 'Request body is too large');
    } catch (_) {
      return _error(502, 'ERPNext file upload failed');
    }
  }

  Future<Response> _forwardJson(
    Request request,
    Future<http.Response> Function(Map<String, dynamic>) operation,
  ) async {
    try {
      final payload = await _readJson(request);
      final response = await operation(payload);
      return _fromERPNext(response);
    } on FormatException {
      return _error(400, 'Request body must be valid JSON');
    } on PayloadTooLargeException {
      return _error(413, 'Request body is too large');
    } catch (_) {
      return _error(502, 'ERPNext request failed');
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final contentLength = int.tryParse(request.headers['content-length'] ?? '');
    if (contentLength != null && contentLength > maxRequestBytes) {
      throw const PayloadTooLargeException();
    }

    final body = await request.readAsString();
    if (body.length > maxRequestBytes) {
      throw const PayloadTooLargeException();
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Request body must be a JSON object');
    }
    return decoded;
  }

  Response _fromERPNext(http.Response response) {
    final contentType = response.headers['content-type'] ?? 'application/json';
    return Response(
      response.statusCode,
      body: response.body,
      headers: {'content-type': contentType},
    );
  }

  Response _error(int statusCode, String message) {
    return Response(
      statusCode,
      body: jsonEncode({'error': message}),
      headers: _jsonHeaders,
    );
  }

  Handler _withCors(Handler handler) {
    return (Request request) async {
      final origin = request.headers['origin'];
      final allowedOrigin =
          origin != null && allowedOrigins.contains(origin) ? origin : null;

      if (request.method == 'OPTIONS') {
        if (allowedOrigin == null) {
          return Response.forbidden('Origin not allowed');
        }
        return Response.ok(
          '',
          headers: _corsHeaders(allowedOrigin),
        );
      }

      final response = await handler(request);
      return response.change(headers: {
        ...response.headers,
        if (allowedOrigin != null) ..._corsHeaders(allowedOrigin),
      });
    };
  }

  static const _jsonHeaders = {'content-type': 'application/json'};
  static Map<String, String> _corsHeaders(String origin) => {
        'access-control-allow-origin': origin,
        'access-control-allow-methods': 'GET, POST, OPTIONS',
        'access-control-allow-headers': 'Authorization, Content-Type',
      };
}

class PayloadTooLargeException implements Exception {
  const PayloadTooLargeException();
}
