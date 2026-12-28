import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../main.dart';
import 'mobile_verification.dart';
import '../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  final AuthService? authService;

  const SignupScreen({super.key, this.authService});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with TickerProviderStateMixin {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;
  bool _isLoading = false;
  late final AuthService _authService;

  final Color primaryColor = Colors.green.shade700;
  final Color backgroundColorStart = Colors.lightGreen.shade50;
  final Color backgroundColorEnd = Colors.green.shade100;
  final Color textFieldFillColor = Colors.white60;
  final Color textColor = Colors.grey.shade800;
  final Color lightTextColor = Colors.grey.shade600;

  String _selectedLanguage = 'en'; // Default to English

  final List<String> backgroundIcons = [
    'assets/icons/apple.png',
    'assets/icons/banana.png',
    'assets/icons/grape.png',
    'assets/icons/guava.png',
    'assets/icons/jackfruit.png',
    'assets/icons/litchi.png',
    'assets/icons/mango.png',
    'assets/icons/orange.png',
    'assets/icons/papaya.png',
    'assets/icons/pear.png',
    'assets/icons/pineapple.png',
    'assets/icons/pomegranate.png',
    'assets/icons/watermelon.png',
  ];

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? FirebaseAuthService();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _controllers = [];
    _animations = [];

    for (int i = 0; i < backgroundIcons.length; i++) {
      final controller = AnimationController(
        vsync: this,
        duration: Duration(seconds: 3 + (i % 3)),
      )..repeat(reverse: true);

      final animation = Tween<double>(
        begin: -6.0 - (i.isEven ? 2.0 : 0.0),
        end: 6.0 + (i.isOdd ? 2.0 : 0.0),
      ).animate(
        CurvedAnimation(
          parent: controller,
          curve: Curves.easeInOut,
        ),
      );

      _controllers.add(controller);
      _animations.add(animation);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _signup(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final email = emailController.text.trim();
    final name = nameController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || name.isEmpty || password.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.fillAllFields),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await _authService.createAccount(email, password);
      if (user == null) {
        throw StateError('Firebase did not return a user');
      }
      await _authService.updateDisplayName(name);

      if (!mounted) return;
      navigator.push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MobileVerificationScreen(
            name: name,
            email: email,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.easeInOut;
            var tween =
                Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
    } on FirebaseAuthException {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.signupFailed),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.signupFailed),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildBackgroundIcons(Size size) {
    const double iconSize = 60.0;
    final List<Offset> positions = [
      Offset(size.width * 0.1, size.height * 0.1),
      Offset(size.width * 0.7, size.height * 0.15),
      Offset(size.width * 0.2, size.height * 0.3),
      Offset(size.width * 0.8, size.height * 0.35),
      Offset(size.width * 0.15, size.height * 0.5),
      Offset(size.width * 0.65, size.height * 0.55),
      Offset(size.width * 0.25, size.height * 0.7),
      Offset(size.width * 0.75, size.height * 0.75),
      Offset(size.width * 0.1, size.height * 0.85),
      Offset(size.width * 0.6, size.height * 0.9),
      Offset(size.width * 0.3, size.height * 0.2),
      Offset(size.width * 0.85, size.height * 0.45),
      Offset(size.width * 0.4, size.height * 0.65),
    ];

    return Stack(
      children: List.generate(backgroundIcons.length, (index) {
        final position = positions[index];
        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            return Positioned(
              top: position.dy + _animations[index].value,
              left: position.dx,
              child: Image.asset(
                backgroundIcons[index],
                width: iconSize,
                height: iconSize,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.error, color: Colors.red);
                },
              ),
            );
          },
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final textTheme = GoogleFonts.latoTextTheme(Theme.of(context).textTheme);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createAccount),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: DropdownButton<String>(
              value: _selectedLanguage,
              icon: Icon(Icons.language, color: primaryColor),
              underline: const SizedBox(),
              style: textTheme.bodyMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedLanguage = newValue;
                    MyApp.of(context)?.setLocale(Locale(newValue));
                  });
                }
              },
              items: [
                DropdownMenuItem(value: 'en', child: Text(l10n.english)),
                DropdownMenuItem(value: 'hi', child: Text(l10n.hindi)),
                DropdownMenuItem(value: 'ml', child: Text(l10n.malayalam)),
                DropdownMenuItem(value: 'ta', child: Text(l10n.tamil)),
                DropdownMenuItem(value: 'te', child: Text(l10n.telugu)),
                DropdownMenuItem(value: 'kn', child: Text(l10n.kannada)),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [backgroundColorStart, backgroundColorEnd],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          _buildBackgroundIcons(size),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Icon(
                    Icons.eco,
                    size: 70,
                    color: primaryColor,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    l10n.createAccount,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  Text(
                    l10n.joinFreshmart,
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(
                      color: lightTextColor,
                    ),
                  ),
                  const SizedBox(height: 40),
                  Card(
                    elevation: 2.0,
                    color: Colors.white.withValues(alpha: 0.7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          _buildTextField(
                            controller: nameController,
                            label: l10n.name,
                            icon: Icons.person_outline,
                            textTheme: textTheme,
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: emailController,
                            label: l10n.email,
                            icon: Icons.email_outlined,
                            textTheme: textTheme,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: passwordController,
                            label: l10n.password,
                            icon: Icons.lock_outline,
                            textTheme: textTheme,
                            obscureText: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : () => _signup(context),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.signUp,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required TextTheme textTheme,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: primaryColor),
        filled: true,
        fillColor: textFieldFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
      style: textTheme.bodyLarge?.copyWith(color: textColor),
    );
  }
}
