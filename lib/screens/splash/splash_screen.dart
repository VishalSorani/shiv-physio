import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/splash/splash_controller.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_rotating_spinner.dart';

class SplashScreen extends BaseScreenView<SplashController> {
  const SplashScreen({super.key});

  static const String splashScreen = '/splash-screen';

  @override
  Widget buildView(BuildContext context) {
    // Respect reduced motion where possible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      controller.configureAnimations(
        enabled: !MediaQuery.of(context).disableAnimations,
      );
    });

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      GetBuilder<SplashController>(
                        id: SplashController.logoId,
                        builder: (c) => FadeTransition(
                          opacity: c.logoOpacity,
                          child: SlideTransition(
                            position: c.logoOffset,
                            child: ScaleTransition(
                              scale: c.logoPulseScale,
                              child: GestureDetector(
                                onTap: c.onLogoTap,
                                child: const _Logo(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      GetBuilder<SplashController>(
                        id: SplashController.textId,
                        builder: (c) => FadeTransition(
                          opacity: c.textOpacity,
                          child: SlideTransition(
                            position: c.textOffset,
                            child: Column(
                              children: [
                                Text(
                                  'Shiv Physiotherapy Clinic'.tr,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.56,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Dr. Pradip Chauhan'.tr,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GetBuilder<SplashController>(
              id: SplashController.footerId,
              builder: (c) => FadeTransition(
                opacity: c.footerOpacity,
                child: SlideTransition(
                  position: c.footerOffset,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 40),
                    child: AppRotatingSpinner(
                      turns: c.animationsEnabled
                          ? c.spinnerTurns
                          : const AlwaysStoppedAnimation(0),
                      color: AppColors.primary,
                      trackColor: AppColors.tint,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      height: 132,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppCard.shadow,
      ),
      child: Image.asset('assets/images/applogo.png'),
    );
  }
}
