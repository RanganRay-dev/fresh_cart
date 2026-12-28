class BackendConfig {
  final String firebaseProjectId;
  final String erpApiUrl;
  final String erpApiKey;
  final String erpApiSecret;
  final int port;
  final Set<String> allowedOrigins;
  final int maxRequestBytes;

  const BackendConfig({
    required this.firebaseProjectId,
    required this.erpApiUrl,
    required this.erpApiKey,
    required this.erpApiSecret,
    required this.port,
    required this.allowedOrigins,
    required this.maxRequestBytes,
  });

  factory BackendConfig.fromEnvironment(Map<String, String> environment) {
    final firebaseProjectId = _required(environment, 'FIREBASE_PROJECT_ID');
    final erpApiUrl = _required(environment, 'ERP_API_URL');
    final erpApiKey = _required(environment, 'ERP_API_KEY');
    final erpApiSecret = _required(environment, 'ERP_API_SECRET');
    final port = int.tryParse(environment['PORT'] ?? '8080');
    final maxRequestBytes =
        int.tryParse(environment['MAX_REQUEST_BYTES'] ?? '5242880');
    final allowedOrigins = (environment['ALLOWED_ORIGINS'] ?? '')
        .split(',')
        .map((origin) => origin.trim())
        .where((origin) => origin.isNotEmpty)
        .toSet();

    if (port == null || port < 1 || port > 65535) {
      throw StateError('PORT must be an integer between 1 and 65535');
    }
    if (maxRequestBytes == null || maxRequestBytes < 1) {
      throw StateError('MAX_REQUEST_BYTES must be a positive integer');
    }
    if (allowedOrigins.isEmpty) {
      throw StateError('ALLOWED_ORIGINS is not configured');
    }

    return BackendConfig(
      firebaseProjectId: firebaseProjectId,
      erpApiUrl: erpApiUrl,
      erpApiKey: erpApiKey,
      erpApiSecret: erpApiSecret,
      port: port,
      allowedOrigins: allowedOrigins,
      maxRequestBytes: maxRequestBytes,
    );
  }

  static String _required(Map<String, String> environment, String key) {
    final value = environment[key]?.trim();
    if (value == null || value.isEmpty) {
      throw StateError('$key is not configured');
    }
    return value;
  }
}
