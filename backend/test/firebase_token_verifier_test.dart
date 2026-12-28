import 'package:fresh_cart_backend/src/firebase_token_verifier.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('accepts a token with valid Firebase claims', () async {
    final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 300;
    final verifier = FirebaseTokenVerifier(
      projectId: 'test-project',
      client: MockClient(
        (_) async => http.Response(
          '''
{
  "aud": "test-project",
  "iss": "https://securetoken.google.com/test-project",
  "sub": "firebase-user-id",
  "exp": "$expiresAt"
}
''',
          200,
        ),
      ),
    );

    expect(await verifier.verify('id-token'), 'firebase-user-id');
  });

  test('rejects a token for another Firebase project', () async {
    final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 300;
    final verifier = FirebaseTokenVerifier(
      projectId: 'test-project',
      client: MockClient(
        (_) async => http.Response(
          '''
{
  "aud": "other-project",
  "iss": "https://securetoken.google.com/test-project",
  "sub": "firebase-user-id",
  "exp": "$expiresAt"
}
''',
          200,
        ),
      ),
    );

    expect(
      () => verifier.verify('id-token'),
      throwsA(isA<FirebaseTokenException>()),
    );
  });
}
