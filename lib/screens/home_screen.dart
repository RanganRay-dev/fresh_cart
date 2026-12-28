import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'order_screen.dart';

class HomeScreen extends StatelessWidget {
  final String name;
  final String email;
  final String phone;

  const HomeScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final user = FirebaseAuth.instance.currentUser;
    final l10n = AppLocalizations.of(context)!;
    final textTheme = GoogleFonts.latoTextTheme(Theme.of(context).textTheme);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.welcomeHome),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              navigator.popUntil((route) => route.isFirst);
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.welcomeUser(name), style: textTheme.headlineMedium),
            const SizedBox(height: 20),
            _buildUserInfoRow(Icons.person, l10n.name, name),
            _buildUserInfoRow(Icons.email, l10n.email, email),
            _buildUserInfoRow(Icons.phone, l10n.phoneNumber, phone),
            _buildUserInfoRow(Icons.verified_user, l10n.verificationStatus,
                user?.phoneNumber != null ? l10n.verified : l10n.notVerified),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderScreen(customerEmail: email),
                  ),
                );
              },
              icon: const Icon(Icons.add_shopping_cart),
              label: Text(l10n.createOrder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 28),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
