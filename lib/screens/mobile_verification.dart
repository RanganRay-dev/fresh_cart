import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'home_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MobileVerificationScreen extends StatefulWidget {
  final String name;
  final String email;

  const MobileVerificationScreen({
    required this.name,
    required this.email,
    Key? key,
  }) : super(key: key);

  @override
  _MobileVerificationScreenState createState() => _MobileVerificationScreenState();
}

class _MobileVerificationScreenState extends State<MobileVerificationScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _isLoading = false;
  String? _verificationId;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final String _testPhoneNumber = "+919901741742"; // Valid Indian test number
  final String _testOtp = "123456";

  Future<void> _sendOtp() async {
    setState(() => _isLoading = true);
    String rawNumber = _phoneController.text.trim();
    // Auto-add +91 if not present
    String phoneNumber = rawNumber.startsWith('+91') ? rawNumber : '+91$rawNumber';

    // Handle test number
    if (phoneNumber == _testPhoneNumber) {
      setState(() {
        _verificationId = 'test_verification_id';
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Test OTP sent')),
      );
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
          _createVendorAndNavigate(phoneNumber);
        },
        verificationFailed: (FirebaseAuthException e) {
          throw Exception(e.message);
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  Future<void> _verifyOtp() async {
    setState(() => _isLoading = true);
    final otpCode = _otpController.text.trim();
    final String phoneNumber = _phoneController.text.startsWith('+91') 
        ? _phoneController.text.trim() 
        : '+91${_phoneController.text.trim()}';

    if (_verificationId == 'test_verification_id' && otpCode == _testOtp) {
      _createVendorAndNavigate(phoneNumber);
      return;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otpCode,
      );
      await _auth.signInWithCredential(credential);
      _createVendorAndNavigate(phoneNumber);
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verification failed: ${e.toString()}')),
      );
    }
  }

  Future<void> _createVendorAndNavigate(String phoneNumber) async {
    try {
      final created = await VendorApi.createVendor(
        widget.name,
        widget.email,
        phoneNumber
      );

      if (created) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              name: widget.name,
              email: widget.email,
              phone: phoneNumber,
            ),
          ),
        );
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to create vendor profile')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.verifyPhoneNumber)),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.phoneNumber,
                prefixText: '+91 ',
                hintText: '9876543210',
              ),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : _sendOtp,
              child: _isLoading 
                ? CircularProgressIndicator()
                : Text(l10n.sendOtp),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.enterOtp,
                hintText: 'XXXXXX',
              ),
            ),
            ElevatedButton(
              onPressed: (_isLoading || _verificationId == null) ? null : _verifyOtp,
              child: _isLoading 
                ? CircularProgressIndicator()
                : Text(l10n.verifyOtp),
            ),
          ],
        ),
      ),
    );
  }
}

class VendorApi {
  static Future<bool> createVendor(String name, String email, String phone) async {
    final url = dotenv.env['ERP_API_URL']!;
    // final url = 'https://corsproxy.io/?http://fruit-vendor.local:8000/api/resource/Vendor';
    final apiKey = dotenv.env['ERP_API_KEY']!;
    
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'token $apiKey',
        },
        body: jsonEncode({
          'vendor_name': name,
          'email': email,
          'mobile': phone,
          'verified': 1
        }),
      );
      
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
