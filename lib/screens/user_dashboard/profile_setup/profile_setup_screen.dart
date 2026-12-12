import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/core/constants/app_constants.dart';
import '/data/base_class/base_screen.dart';
import '/screens/user_dashboard/profile_setup/profile_setup_controller.dart';
import '/widgets/app_google_logo.dart';
import '/widgets/app_kit.dart';

/// First step after signing in: the few details the clinic needs.
class ProfileSetupScreen extends BaseScreenView<ProfileSetupController> {
  const ProfileSetupScreen({super.key});

  static const String profileSetupScreen = '/profile-setup';

  @override
  Widget buildView(BuildContext context) {
    return _DetailsPage(
      title: 'About you'.tr,
      subtitle: 'One quick step before you start'.tr,
      showBack: false,
      buttonLabel: 'Continue'.tr,
      onSubmit: controller.onContinue,
      footer: (c) => AppTappable(
        onTap: c.onConsentChanged,
        selected: c.consent,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: AppConstants.shortAnimation,
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.consent ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: c.consent ? AppColors.primary : AppColors.outline,
                  width: 2,
                ),
              ),
              child: c.consent
                  ? const AppIcon(AppIcons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'I consent to the clinic storing my health records to provide '
                        'treatment.'
                    .tr,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Same form, opened from the profile tab.
class PersonalDetailsScreen extends BaseScreenView<ProfileSetupController> {
  const PersonalDetailsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return _DetailsPage(
      title: 'Personal details'.tr,
      buttonLabel: 'Save'.tr,
      onSubmit: controller.onSave,
    );
  }
}

class _DetailsPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final String buttonLabel;
  final VoidCallback onSubmit;
  final Widget Function(ProfileSetupController c)? footer;

  const _DetailsPage({
    required this.title,
    this.subtitle,
    this.showBack = true,
    required this.buttonLabel,
    required this.onSubmit,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(
        title: title,
        subtitle: subtitle,
        showBack: showBack,
      ),
      body: GetBuilder<ProfileSetupController>(
        id: ProfileSetupController.formId,
        builder: (c) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            _AccountCard(controller: c),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Full name'.tr,
              controller: c.nameController,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Mobile number'.tr,
              controller: c.phoneController,
              keyboardType: TextInputType.phone,
              helper: 'The clinic uses this to call you.'.tr,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Age'.tr,
              controller: c.ageController,
              keyboardType: TextInputType.number,
              maxLength: 3,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 18),
            AppField(
              label: 'Gender'.tr,
              child: Row(
                children: [
                  for (final gender in ProfileSetupController.genders) ...[
                    AppChoiceChip(
                      label: gender.capitalizeFirst!.tr,
                      selected: c.gender == gender,
                      onTap: () => c.onGenderChanged(gender),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Address (optional)'.tr,
              controller: c.addressController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            if (footer != null) ...[const SizedBox(height: 18), footer!(c)],
          ],
        ),
      ),
      bottomNavigationBar: GetBuilder<ProfileSetupController>(
        id: ProfileSetupController.buttonId,
        builder: (c) => AppBottomBar(
          child: AppButton(
            buttonLabel,
            isLoading: c.isSaving,
            onPressed: onSubmit,
          ),
        ),
      ),
    );
  }
}

/// Photo, name and the Google account in use.
class _AccountCard extends StatelessWidget {
  final ProfileSetupController controller;

  const _AccountCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          AppTappable(
            onTap: c.onPhotoTap,
            semanticLabel: 'Change photo'.tr,
            child: AppAvatar(
              name: c.nameController.text,
              imageUrl: c.avatarUrl,
              size: 52,
              background: AppColors.peach,
              foreground: AppColors.ink,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                AppTextLink('Change photo'.tr, onTap: c.onPhotoTap),
              ],
            ),
          ),
          const AppGoogleLogo(size: 22),
        ],
      ),
    );
  }
}
