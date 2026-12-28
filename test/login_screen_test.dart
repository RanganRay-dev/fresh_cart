import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:fruit_vendor_app/screens/login_screen.dart';
import 'package:fruit_vendor_app/services/auth_service.dart';

void main() {
  testWidgets('login uses the injected authentication service', (tester) async {
    final authService = FakeAuthService();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoginScreen(authService: authService),
      ),
    );

    await tester.enterText(
      find.byType(TextField).at(0),
      'asha@example.com',
    );
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    final loginButton = find.byType(ElevatedButton);
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pump();

    expect(authService.signInCalls, [
      ('asha@example.com', 'secret123'),
    ]);
  });
}

class FakeAuthService implements AuthService {
  final List<(String, String)> signInCalls = [];

  @override
  Future<AuthUser?> signIn(String email, String password) async {
    signInCalls.add((email, password));
    return AuthUser(uid: 'user-id', email: email);
  }

  @override
  Future<AuthUser?> createAccount(String email, String password) async {
    throw UnimplementedError();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> updateDisplayName(String displayName) async {}
}
