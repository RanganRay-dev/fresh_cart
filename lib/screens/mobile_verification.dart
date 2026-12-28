import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_utils.dart';
import '../services/api_services.dart';
import 'create_profile.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MobileVerificationScreen extends StatefulWidget {
  final String name;
  final String email;
  final ERPNextApiService? apiService;

  const MobileVerificationScreen({
    required this.name,
    required this.email,
    this.apiService,
    super.key,
  });

  @override
  MobileVerificationScreenState createState() =>
      MobileVerificationScreenState();
}

class MobileVerificationScreenState extends State<MobileVerificationScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _isLoading = false;
  String? _verificationId;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final ERPNextApiService _apiService;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ERPNextApiService();
  }

  Future<void> _sendOtp() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    final phoneNumber = normalizePhoneNumber(_phoneController.text);
    if (!isValidPhoneNumber(phoneNumber)) {
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.invalidPhoneNumberFormat)),
      );
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await _linkPhoneCredential(credential);
            if (mounted) {
              await _createVendorAndNavigate(phoneNumber);
            }
          } catch (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.authenticationFailed)),
            );
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          messenger.showSnackBar(
            SnackBar(content: Text(_phoneErrorMessage(e, l10n))),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.authenticationFailed)),
      );
    }
  }

  Future<void> _verifyOtp() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    final otpCode = _otpController.text.trim();
    final phoneNumber = normalizePhoneNumber(_phoneController.text);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otpCode,
      );
      await _linkPhoneCredential(credential);
      await _createVendorAndNavigate(phoneNumber);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final message = e is FirebaseAuthException
          ? _phoneErrorMessage(e, l10n)
          : l10n.authenticationFailed;
      messenger.showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _linkPhoneCredential(PhoneAuthCredential credential) async {
    final user = _auth.currentUser;
    if (user == null) {
      await _auth.signInWithCredential(credential);
      return;
    }
    await user.linkWithCredential(credential);
  }

  String _phoneErrorMessage(
    FirebaseAuthException error,
    AppLocalizations l10n,
  ) {
    switch (error.code) {
      case 'invalid-phone-number':
        return l10n.invalidPhoneNumberFormat;
      case 'quota-exceeded':
        return l10n.quotaExceeded;
      case 'invalid-verification-code':
        return l10n.invalidVerificationCode;
      default:
        return l10n.authenticationFailed;
    }
  }

  Future<void> _createVendorAndNavigate(String phoneNumber) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _apiService.createVendor(
        name: widget.name,
        email: widget.email,
        phone: phoneNumber,
      );

      if (!mounted) return;
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => CreateProfileScreen(
            name: widget.name,
            email: widget.email,
            phone: phoneNumber,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.signupFailed)),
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
              child:
                  _isLoading ? CircularProgressIndicator() : Text(l10n.sendOtp),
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
              onPressed:
                  (_isLoading || _verificationId == null) ? null : _verifyOtp,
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
