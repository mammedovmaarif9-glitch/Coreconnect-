import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../widgets/auth_form.dart';
import 'register_screen.dart';
import 'phone_login_screen.dart';
import '../../../services/auth_service.dart';
import '../../../services/profile_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;

  final AuthService _authService = AuthService();
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  late final Future<void> _googleSignInInitialization;

  @override
  void initState() {
    super.initState();

    _googleSignInInitialization = _googleSignIn.initialize();
  }

  Future<void> _signInWithGoogle() async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      await _googleSignInInitialization;

      final googleUser = await _googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw Exception('Google ID token alınmadı.');
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      await ProfileService.instance.ensureProfile();
    } on FirebaseAuthException catch (e) {
      _showError(
        'Firebase xətası: ${e.code} - ${e.message ?? ''}',
      );
    } catch (e) {
      _showError('Google girişi alınmadı: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openPhoneLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PhoneLoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.forum_rounded,
                  size: 76,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Core Connect',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hesabına daxil ol',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 36),
                AuthForm(
                  isRegister: false,
                  onSubmit: (username, email, password) async {
                    try {
                      await _authService.login(
                        email: email,
                        password: password,
                      );
                    } on FirebaseAuthException catch (e) {
                      _showError(
                        'Giriş xətası: ${e.code} - ${e.message ?? ''}',
                      );
                    } catch (e) {
                      _showError('Giriş zamanı xəta: $e');
                    }
                  },
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _signInWithGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 30),
                  label: Text(
                    _loading ? 'Gözləyin...' : 'Google ilə davam et',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _openPhoneLogin,
                  icon: const Icon(Icons.phone_android),
                  label: const Text('Telefon nömrəsi ilə daxil ol'),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Hesabın yoxdur? Qeydiyyatdan keç',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
