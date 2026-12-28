import 'dart:convert';

import 'package:http/http.dart' as http;

class FirebaseTokenVerifier {
  final String projectId;
  final http.Client client;

  FirebaseTokenVerifier({
    required this.projectId,
    http.Client? client,
  }) : client = client ?? http.Client();

  Future<String> verify(String idToken) async {
    final response = await client.get(
      Uri.parse(
        'https://oauth2.googleapis.com/tokeninfo'
        '?id_token=${Uri.encodeQueryComponent(idToken)}',
      ),
    );

    if (response.statusCode != 200) {
      throw FirebaseTokenException('Firebase token was rejected');
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic>) {
      throw FirebaseTokenException('Firebase token response was invalid');
    }

    final expectedIssuer = 'https://securetoken.google.com/$projectId';
    final audience = payload['aud'];
    final issuer = payload['iss'];
    final subject = payload['sub'];
    final expiry = int.tryParse(payload['exp']?.toString() ?? '');

    if (audience != projectId ||
        issuer != expectedIssuer ||
        subject is! String ||
        subject.isEmpty ||
        expiry == null ||
        expiry <= DateTime.now().millisecondsSinceEpoch ~/ 1000) {
      throw FirebaseTokenException('Firebase token claims were invalid');
    }

    return subject;
  }
}

class FirebaseTokenException implements Exception {
  final String message;

  const FirebaseTokenException(this.message);

  @override
  String toString() => message;
}
