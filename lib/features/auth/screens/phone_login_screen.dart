import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_connect/services/profile_service.dart';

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
      SnackBar(content: Text(message)),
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

          _showMessage(
            'SMS xətası: ${e.message ?? e.code}',
          );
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Telefon ilə giriş'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.phone_android,
                  size: 76,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Core Connect',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _codeSent
                      ? 'SMS ilə gələn kodu daxil et'
                      : 'Telefon nömrəni daxil et',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                if (!_codeSent) ...[
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 9,
                    decoration: const InputDecoration(
                      labelText: 'Telefon nömrəsi',
                      prefixText: '+994 ',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                      hintText: '501234567',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _loading ? null : _sendCode,
                    child: Text(
                      _loading ? 'Göndərilir...' : 'SMS kodu göndər',
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: '6 rəqəmli SMS kodu',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _loading ? null : _verifyCode,
                    child: Text(
                      _loading ? 'Yoxlanılır...' : 'Təsdiqlə və daxil ol',
                    ),
                  ),
                  TextButton(
                    onPressed: _loading ? null : _sendCode,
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
                    child: const Text('Nömrəni dəyiş'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
