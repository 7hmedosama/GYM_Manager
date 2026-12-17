import 'package:flutter/material.dart';

extension ContextExtensions on BuildContext {
  void showSnackBar(
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    final color = isError
        ? const Color(0xFFE05252)
        : isSuccess
        ? const Color(0xFF49C98A)
        : const Color(0xFF282B33);
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo')),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
}

extension DoubleExtensions on double {
  String toEGP() => '${toStringAsFixed(0)} ج.م';
}
