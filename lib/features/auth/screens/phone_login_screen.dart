import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_connect/services/profile_service.dart';

import '../../../core/theme/app_background.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();

  String? _verificationId;
  int? _resendToken;

  bool _codeSent = false;
  bool _loading = false;

  String _phoneNumber = '';

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF252B40),
      ),
    );
  }

  Future<void> _ensureUserDocument(User user) async {
    final reference =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    final document = await reference.get();

    if (!document.exists) {
      await reference.set({
        'uid': user.uid,
        'username': user.displayName ?? 'İstifadəçi',
        'email': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'photoUrl': user.photoURL,
        'phoneNumber': user.phoneNumber,
        'isOnline': false,
      });
    } else {
      await reference.update({
        'phoneNumber': user.phoneNumber,
      });
    }
  }

  Future<void> _finishLogin(UserCredential credential) async {
    final user = credential.user;

    if (user == null) {
      throw Exception('İstifadəçi tapılmadı.');
    }

    await _ensureUserDocument(user);
    await ProfileService.instance.ensureProfile();

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  Future<void> _sendCode() async {
    if (_loading) return;

    final digits = _phoneController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    if (digits.length != 9) {
      _showMessage('Telefon nömrəsini 9 rəqəm olaraq daxil et.');
      return;
    }

    _phoneNumber = '+994$digits';

    setState(() => _loading = true);

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final result =
                await FirebaseAuth.instance.signInWithCredential(credential);

            await _finishLogin(result);
          } catch (e) {
            if (mounted) {
              setState(() => _loading = false);
            }
            _showMessage('Giriş xətası: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;

          setState(() => _loading = false);

          _showMessage('SMS xətası: ${e.message ?? e.code}');
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;

          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _codeSent = true;
            _loading = false;
          });

          _showMessage('Təsdiq kodu göndərildi.');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Xəta: $e');
    }
  }

  Future<void> _verifyCode() async {
    if (_loading) return;

    final code = _codeController.text.trim();

    if (code.length != 6 || _verificationId == null) {
      _showMessage('6 rəqəmli təsdiq kodunu daxil et.');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );

      final result =
          await FirebaseAuth.instance.signInWithCredential(credential);

      await _finishLogin(result);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Təsdiq xətası: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Xəta: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: const Text(
            'Telefon ilə giriş',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 28,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF9B6DFF),
                              Color(0xFF397BFF),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF865CFF)
                                  .withValues(alpha: 0.35),
                              blurRadius: 30,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.phone_android_rounded,
                          size: 46,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Core Connect',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _codeSent
                          ? 'SMS ilə gələn kodu daxil et'
                          : 'Telefon nömrəni daxil et',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF11182B).withValues(alpha: 0.76),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.09),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 25,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_codeSent) ...[
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 9,
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                label: 'Telefon nömrəsi',
                                icon: Icons.phone_rounded,
                                prefix: '+994 ',
                                hint: '501234567',
                              ),
                            ),
                            const SizedBox(height: 20),
                            _actionButton(
                              label: 'SMS kodu göndər',
                              loadingLabel: 'Göndərilir...',
                              onPressed: _sendCode,
                            ),
                          ] else ...[
                            TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              style: const TextStyle(
                                color: Colors.white,
                                letterSpacing: 5,
                                fontSize: 20,
                              ),
                              decoration: _inputDecoration(
                                label: '6 rəqəmli SMS kodu',
                                icon: Icons.lock_outline_rounded,
                                hint: '000000',
                              ),
                            ),
                            const SizedBox(height: 20),
                            _actionButton(
                              label: 'Təsdiqlə və daxil ol',
                              loadingLabel: 'Yoxlanılır...',
                              onPressed: _verifyCode,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _loading ? null : _sendCode,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFB99AFF),
                              ),
                              child: const Text('Kodu yenidən göndər'),
                            ),
                            TextButton(
                              onPressed: _loading
                                  ? null
                                  : () {
                                      setState(() {
                                        _codeSent = false;
                                        _codeController.clear();
                                      });
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white70,
                              ),
                              child: const Text('Nömrəni dəyiş'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Təhlükəsiz giriş üçün telefon təsdiqi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.42),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? prefix,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.65),
      ),
      hintText: hint,
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.3),
      ),
      prefixText: prefix,
      prefixStyle: const TextStyle(color: Colors.white),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFFB99AFF),
      ),
      counterStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.5),
      ),
      filled: true,
      fillColor: const Color(0xFF202740).withValues(alpha: 0.7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFF9B6DFF),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required String loadingLabel,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF9B6DFF),
              Color(0xFF397BFF),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7655E8).withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: _loading ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
