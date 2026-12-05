import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/auth_card.dart';
import '../custom_widgets/custom_textField.dart';
import '../services/auth_service.dart';

class registerPage extends StatefulWidget {
  const registerPage({super.key});

  @override
  State<registerPage> createState() => _registerPageState();
}

class _registerPageState extends State<registerPage> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _loading = false;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _onRegister() async {
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmController.text;

    if (first.isEmpty || email.isEmpty || password.isEmpty) {
      _showMessage('Please fill in all required fields.');
      return;
    }
    if (password != confirm) {
      _showMessage('Passwords do not match.');
      return;
    }

    setState(() => _loading = true);
    final error = await _authService.register(
      email,
      password,
      name: '$first $last'.trim(),
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      _showMessage(error);
    }
    // On success the router sees the new user and moves to /dashboard.
  }

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      title: 'Create account',
      subtitle: 'Start a campaign or back one',
      children: [
        Row(
          children: [
            Expanded(
              child: customTextField(
                  firstNameController, 'First name', Icons.person_outline),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: customTextField(
                  lastNameController, 'Last name', Icons.person_outline),
            ),
          ],
        ),
        const SizedBox(height: 14),
        customTextField(emailController, 'Email', Icons.email_outlined,
            keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        customTextField(passwordController, 'Password', Icons.lock_outline,
            obscure: true),
        const SizedBox(height: 14),
        customTextField(
            confirmController, 'Confirm password', Icons.lock_outline,
            obscure: true),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _loading ? null : _onRegister,
          child: _loading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Register'),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Already a member?',
                style: TextStyle(color: Colors.white70)),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => context.go('/loginPage'),
              child: const Text('Login'),
            ),
          ],
        ),
      ],
    );
  }
}
