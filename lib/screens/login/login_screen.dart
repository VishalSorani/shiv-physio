import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/login/login_controller.dart';
import '/widgets/app_google_logo.dart';
import '/widgets/app_kit.dart';

class LoginScreen extends BaseScreenView<LoginController> {
  const LoginScreen({super.key});

  static const String loginScreen = '/login-screen';

  @override
  Widget buildView(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: Column(
          children: [
            const Expanded(child: _Hero()),
            _SignInPanel(controller: controller),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -150,
          top: -120,
          child: _circle(
            340,
            border: Border.all(
              color: AppColors.peach.withValues(alpha: 0.12),
              width: 48,
            ),
          ),
        ),
        Positioned(
          left: -60,
          top: 300,
          child: _circle(160, color: AppColors.peach.withValues(alpha: 0.10)),
        ),
        SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 36).clamp(0, 2000),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Brand(),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: _Headline(),
                    ),
                    _Features(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _circle(double size, {Color? color, BoxBorder? border}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: border,
    ),
  );
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Image.asset('assets/images/applogo.png'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Shiv Physiotherapy\nClinic'.tr,
            style: const TextStyle(
              fontSize: 15,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const AppLanguageButton(),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Your recovery,\n'.tr,
            children: [
              TextSpan(
                text: 'one tap away.'.tr,
                style: const TextStyle(color: AppColors.peach),
              ),
            ],
          ),
          style: const TextStyle(
            fontSize: 36,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.08,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Book sessions, follow your home exercises and keep every report '
                  'in one place.'
              .tr,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
            color: AppColors.onPrimarySoft,
          ),
        ),
      ],
    );
  }
}

class _Features extends StatelessWidget {
  const _Features();

  static List<(AppIcons, String)> get _items => [
    (AppIcons.calendar, 'Book visits on live availability'.tr),
    (AppIcons.pulse, 'Exercises from your physiotherapist'.tr),
    (AppIcons.receipt, 'Reports and bills on your phone'.tr),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, (icon, label)) in _items.indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AppIconTile(
                  icon,
                  size: 36,
                  iconSize: 20,
                  background: AppColors.peach,
                  color: AppColors.ink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SignInPanel extends StatefulWidget {
  final LoginController controller;

  const _SignInPanel({required this.controller});

  @override
  State<_SignInPanel> createState() => _SignInPanelState();
}

class _SignInPanelState extends State<_SignInPanel> {
  late final _terms = TapGestureRecognizer()
    ..onTap = widget.controller.onTermsTap;
  late final _privacy = TapGestureRecognizer()
    ..onTap = widget.controller.onPrivacyTap;

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      color: AppColors.primary,
      decoration: TextDecoration.underline,
    );
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GetBuilder<LoginController>(
                id: LoginController.buttonId,
                builder: (c) => AppButton(
                  'Continue with Google'.tr,
                  height: 58,
                  style: AppButtonStyle.google,
                  leading: const AppGoogleLogo(),
                  isLoading: c.isSigningIn,
                  onPressed: c.onGoogleSignIn,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Doctor? Use the clinic's Google account to open the doctor "
                        'app.'
                    .tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  text: 'By continuing you agree to the '.tr,
                  children: [
                    TextSpan(text: 'Terms'.tr, style: link, recognizer: _terms),
                    TextSpan(text: ' and '.tr),
                    TextSpan(
                      text: 'Privacy Policy'.tr,
                      style: link,
                      recognizer: _privacy,
                    ),
                    TextSpan(text: '.'.tr),
                  ],
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
