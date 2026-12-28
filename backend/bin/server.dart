import 'dart:io';

import 'package:fresh_cart_backend/src/config.dart';
import 'package:fresh_cart_backend/src/erpnext_client.dart';
import 'package:fresh_cart_backend/src/firebase_token_verifier.dart';
import 'package:fresh_cart_backend/src/router.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final config = BackendConfig.fromEnvironment(Platform.environment);
  final tokenVerifier = FirebaseTokenVerifier(
    projectId: config.firebaseProjectId,
  );
  final erpNextClient = ERPNextClient(
    baseUrl: config.erpApiUrl,
    apiKey: config.erpApiKey,
    apiSecret: config.erpApiSecret,
  );
  final handler = BackendRouter(
    tokenVerifier: tokenVerifier,
    erpNextClient: erpNextClient,
    allowedOrigins: config.allowedOrigins,
    maxRequestBytes: config.maxRequestBytes,
  ).handler;

  final server =
      await shelf_io.serve(handler, InternetAddress.anyIPv4, config.port);
  stdout.writeln('Fresh Cart backend listening on port ${server.port}');
}
