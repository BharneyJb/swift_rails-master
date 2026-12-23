import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../config/theme/app_palette.dart';

/// The short messages that slide up from the bottom, in one consistent style.
class AppSnack {
  AppSnack._();

  static void info(String title, String message) =>
      _show(title, message, Icons.info_rounded, AppPalette.dark.brand);

  static void success(String title, String message) => _show(
      title, message, Icons.check_circle_rounded, AppPalette.dark.success);

  static void error(String title, String message) =>
      _show(title, message, Icons.error_rounded, AppPalette.dark.danger);

  static void _show(String title, String message, IconData icon, Color tone) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF241A3B),
      colorText: Colors.white,
      icon: Icon(icon, color: tone),
      margin: const EdgeInsets.all(16),
      borderRadius: 16,
      duration: const Duration(seconds: 4),
    );
  }
}
