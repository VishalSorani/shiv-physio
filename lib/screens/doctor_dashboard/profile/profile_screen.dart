import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/doctor_dashboard/profile/profile_controller.dart';
import '/widgets/app_kit.dart';

/// Photo, name, qualifications and fee.
class DoctorProfileScreen extends BaseScreenView<DoctorProfileController> {
  const DoctorProfileScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 16);
    final c = controller;
    return _FormPage(
      title: 'Doctor profile'.tr,
      children: [
        const _Photo(),
        const SizedBox(height: 18),
        AppTextField(
          label: 'Name'.tr,
          controller: c.nameController,
          textCapitalization: TextCapitalization.words,
        ),
        gap,
        AppTextField(
          label: 'Designation'.tr,
          controller: c.titleController,
          hint: 'Consultant physiotherapist'.tr,
          textCapitalization: TextCapitalization.sentences,
        ),
        gap,
        AppTextField(
          label: 'Qualifications'.tr,
          controller: c.qualificationsController,
          hint: 'BPT, MPT (Ortho)',
        ),
        gap,
        AppTextField(
          label: 'Treats'.tr,
          controller: c.specializationsController,
          hint: 'Back pain, sports injury, post-surgery'.tr,
          helper: 'Separate with commas.'.tr,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 2,
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: 'Years of experience'.tr,
                controller: c.experienceController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Fee per visit'.tr,
                controller: c.feeController,
                prefixText: '₹ ',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Clinic name, address and phone number.
class ClinicProfileScreen extends BaseScreenView<DoctorProfileController> {
  const ClinicProfileScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 16);
    final c = controller;
    return _FormPage(
      title: 'Clinic profile'.tr,
      children: [
        AppTextField(
          label: 'Clinic name'.tr,
          controller: c.clinicNameController,
          textCapitalization: TextCapitalization.words,
        ),
        gap,
        AppTextField(
          label: 'Address'.tr,
          controller: c.clinicAddressController,
          helper: 'Patients use this for directions.'.tr,
          textCapitalization: TextCapitalization.words,
          maxLines: 3,
        ),
        gap,
        AppTextField(
          label: 'Phone number'.tr,
          controller: c.phoneController,
          helper: 'Patients call this number from the app.'.tr,
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }
}

class _FormPage extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _FormPage({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(
        title: title,
        subtitle: 'Patients see this in their app'.tr,
      ),
      body: GetBuilder<DoctorProfileController>(
        id: DoctorProfileController.contentId,
        builder: (c) {
          if (c.isLoading) return const AppLoading();
          if (c.failed) {
            return AppEmptyState(
              title: 'Could not load your profile'.tr,
              message: 'Check your internet connection and try again.'.tr,
              actionLabel: 'Try again'.tr,
              onAction: c.load,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: children,
          );
        },
      ),
      bottomNavigationBar: GetBuilder<DoctorProfileController>(
        id: DoctorProfileController.savingId,
        builder: (c) => AppBottomBar(
          child: AppButton(
            'Save'.tr,
            isLoading: c.isSaving,
            onPressed: c.isLoading || c.failed ? null : c.onSave,
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DoctorProfileController>(
      id: DoctorProfileController.photoId,
      builder: (c) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: c.onPhotoTap,
        child: Row(
          children: [
            AppAvatar(
              name: c.nameController.text,
              imageUrl: c.avatarUrl,
              size: 60,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.email.isNotEmpty)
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
                  Text(
                    c.isUploadingPhoto ? 'Uploading…'.tr : 'Change photo'.tr,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
