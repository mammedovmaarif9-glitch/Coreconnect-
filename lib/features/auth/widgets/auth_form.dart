import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/utils/validators.dart';

class AuthForm extends StatefulWidget {
  final bool isRegister;

  final Future<void> Function(
    String username,
    String email,
    String password,
  ) onSubmit;

  const AuthForm({
    super.key,
    required this.isRegister,
    required this.onSubmit,
  });

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final formKey = GlobalKey<FormState>();
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscurePassword = true;
  bool loading = false;

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (loading || !formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await widget.onSubmit(
        usernameController.text.trim(),
        emailController.text.trim(),
        passwordController.text,
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty || Validators.email(email) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Əvvəlcə düzgün email ünvanını daxil et.'),
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Şifrə bərpa linki email ünvanına göndərildi.'),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Firebase xətası: ${e.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isRegister) ...[
            TextFormField(
              controller: usernameController,
              validator: Validators.username,
              decoration: const InputDecoration(
                labelText: 'İstifadəçi adı',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: passwordController,
            obscureText: obscurePassword,
            validator: widget.isRegister
                ? Validators.password
                : (value) =>
                    value == null || value.isEmpty ? 'Şifrəni daxil et' : null,
            decoration: InputDecoration(
              labelText: 'Şifrə',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    obscurePassword = !obscurePassword;
                  });
                },
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (!widget.isRegister)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: loading ? null : resetPassword,
                child: const Text('Şifrəni unutdum?'),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: loading ? null : submit,
              child: Text(
                loading
                    ? 'Gözləyin...'
                    : widget.isRegister
                        ? 'Qeydiyyatdan keç'
                        : 'Daxil ol',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
