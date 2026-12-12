import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/screens/force_update/force_update_controller.dart';
import '/widgets/app_kit.dart';

class ForceUpdateScreen extends StatelessWidget {
  static const String forceUpdateScreen = '/force_update';

  const ForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: GetBuilder<ForceUpdateController>(
              id: ForceUpdateController.contentId,
              builder: (c) => Column(
                children: [
                  const AppIconTile(
                    AppIcons.download,
                    size: 112,
                    iconSize: 48,
                    radius: 56,
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Please update the app'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Version @version is ready. You need it to keep using the app.'
                        .trParams({'version': c.latestVersion}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: GetBuilder<ForceUpdateController>(
        id: ForceUpdateController.buttonId,
        builder: (c) => AppBottomBar(
          child: AppButton(
            'Update now'.tr,
            icon: AppIcons.download,
            onPressed: c.onUpdateTap,
          ),
        ),
      ),
    );
  }
}
