import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/core/constants/app_colors.dart';

class AppSnackBar {
  AppSnackBar._();

  static void _show({
    required String title,
    required String message,
    required Color backgroundColor,
    Color textColor = AppColors.background,
    IconData? icon,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    EdgeInsets margin = const EdgeInsets.all(16),
    double borderRadius = 16,
  }) {
    if (Get.isSnackbarOpen) {
      try {
        Get.closeAllSnackbars();
      } catch (error) {
        // When the previous snackbar is already disposed, GetX can throw.
        debugPrint('Failed to close snackbar: $error');
      }
    }

    Get.snackbar(
      title,
      message,
      snackPosition: position,
      backgroundColor: backgroundColor,
      colorText: textColor,
      duration: duration,
      margin: margin,
      borderRadius: borderRadius,
      snackStyle: SnackStyle.FLOATING,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOut,
      overlayBlur: 0,
      icon: icon != null ? Icon(icon, color: textColor) : null,
      titleText: Text(
        title.tr,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      messageText: Text(
        message.tr,
        style: TextStyle(fontSize: 13.5, color: textColor),
      ),
    );
  }

  static void success({
    required String title,
    required String message,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    IconData icon = Icons.check_circle_rounded,
  }) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.success,
      position: position,
      duration: duration,
      icon: icon,
    );
  }

  static void error({
    required String title,
    required String message,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 4),
    IconData icon = Icons.error_rounded,
  }) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.danger,
      position: position,
      duration: duration,
      icon: icon,
    );
  }

  static void warning({
    required String title,
    required String message,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 4),
    IconData icon = Icons.warning_amber_rounded,
  }) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.warning,
      position: position,
      duration: duration,
      icon: icon,
    );
  }

  static void info({
    required String title,
    required String message,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    IconData icon = Icons.info_rounded,
  }) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.info,
      position: position,
      duration: duration,
      icon: icon,
    );
  }

  static void comingSoon({
    String message = 'Coming soon',
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 2),
  }) {
    if (Get.isSnackbarOpen) {
      try {
        Get.closeAllSnackbars();
      } catch (error) {
        debugPrint('Failed to close snackbar: $error');
      }
    }

    Get.snackbar(
      '',
      '',
      snackPosition: position,
      backgroundColor: AppColors.info,
      colorText: AppColors.background,
      duration: duration,
      margin: const EdgeInsets.all(16),
      borderRadius: 16,
      snackStyle: SnackStyle.FLOATING,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOut,
      overlayBlur: 0,
      titleText: const SizedBox.shrink(),
      messageText: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.background,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
