import 'package:fresh_cart_backend/src/config.dart';
import 'package:test/test.dart';

void main() {
  test('loads allowed origins and request size', () {
    final config = BackendConfig.fromEnvironment({
      'FIREBASE_PROJECT_ID': 'test-project',
      'ERP_API_URL': 'https://erp.example',
      'ERP_API_KEY': 'key',
      'ERP_API_SECRET': 'secret',
      'ALLOWED_ORIGINS': 'https://app.example, https://admin.example',
      'MAX_REQUEST_BYTES': '1024',
    });

    expect(config.allowedOrigins, {
      'https://app.example',
      'https://admin.example',
    });
    expect(config.maxRequestBytes, 1024);
  });

  test('requires an allowed origin', () {
    expect(
      () => BackendConfig.fromEnvironment({
        'FIREBASE_PROJECT_ID': 'test-project',
        'ERP_API_URL': 'https://erp.example',
        'ERP_API_KEY': 'key',
        'ERP_API_SECRET': 'secret',
      }),
      throwsA(isA<StateError>()),
    );
  });
}
