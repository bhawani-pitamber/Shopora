import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';

/// Small helpers for consistent snackbars and dialogs.
class Ui {
  Ui._();

  static void success(String message, {String title = 'Success'}) =>
      _show(title, message, AppColors.success);

  static void error(String message, {String title = 'Something went wrong'}) =>
      _show(title, message, AppColors.error);

  static void info(String message, {String title = 'Notice'}) =>
      _show(title, message, AppColors.primary);

  static void _show(String title, String message, Color color) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    Get.snackbar(
      title,
      message,
      backgroundColor: color,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(14),
      borderRadius: 14,
      duration: const Duration(seconds: 3),
    );
  }

  /// Returns true if the user confirmed.
  static Future<bool> confirm({
    required String title,
    required String message,
    String confirmText = 'Confirm',
    bool destructive = false,
  }) async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(
              foregroundColor:
                  destructive ? AppColors.error : AppColors.primary,
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Asks for a text value (used for rejection reasons). Returns null if cancelled.
  static Future<String?> askText({
    required String title,
    required String hint,
    String confirmText = 'Submit',
    bool required = true,
  }) async {
    final controller = TextEditingController();
    final result = await Get.dialog<String>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 300,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final text = controller.text.trim();
              if (required && text.length < 3) return;
              Get.back(result: text);
            },
            child: Text(confirmText),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
