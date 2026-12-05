import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/auth_card.dart';
import '../custom_widgets/custom_textField.dart';
import '../services/auth_service.dart';

class loginPage extends StatefulWidget {
  const loginPage({super.key});

  @override
  State<loginPage> createState() => _loginPageState();
}

class _loginPageState extends State<loginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final AuthService _authService=AuthService();
  bool _loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    setState(() => _loading = true);
    final error = await _authService.login(
      emailController.text,
      passwordController.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    // On success the router redirects to /dashboard.
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      title: 'Welcome back',
      subtitle: 'Log in to keep backing great projects',
      children: [
        customTextField(emailController, 'Email', Icons.email_outlined,
            keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        customTextField(passwordController, 'Password', Icons.lock_outline,
            obscure: true),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _loading ? null : _onLogin,
          child: _loading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Login'),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('New here?', style: TextStyle(color: Colors.white70)),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => context.go('/registerPage'),
              child: const Text('Register!'),
            ),
          ],
        ),
      ],
    );
  }
}
