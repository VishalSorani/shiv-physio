import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/widgets/app_kit.dart';

/// Dialog shown when the clinic does not serve the patient's city.
class ServiceUnavailableDialog extends StatelessWidget {
  const ServiceUnavailableDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const ServiceUnavailableDialog(),
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AppIconTile(AppIcons.pin, size: 56)),
            const SizedBox(height: 16),
            Text(
              'Not in your city yet'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Shiv Physiotherapy is not available in your city right now. '
                      'We hope to be there soon.'
                  .tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 22),
            AppButton('OK'.tr, onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
  }
}
