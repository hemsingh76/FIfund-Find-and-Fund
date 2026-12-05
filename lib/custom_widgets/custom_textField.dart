import 'package:flutter/material.dart';

// Pill-shaped text field. The look (fill colour, rounded corners) comes from
// AppTheme's inputDecorationTheme.
Widget customTextField(
  TextEditingController controller,
  String label,
  IconData icon, {
  bool obscure = false,
  TextInputType? keyboardType,
}) {
  return TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      hintText: label,
      prefixIcon: Icon(icon),
    ),
  );
}
