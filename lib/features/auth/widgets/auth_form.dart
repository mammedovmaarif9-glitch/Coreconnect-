import 'package:flutter/material.dart';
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
            validator: Validators.password,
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
          const SizedBox(height: 24),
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
