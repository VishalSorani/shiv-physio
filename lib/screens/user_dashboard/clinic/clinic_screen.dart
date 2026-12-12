import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/user_dashboard/clinic/clinic_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

class ClinicBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ClinicController>(
      () => ClinicController(Get.find<AppointmentsRepository>()),
    );
  }
}

/// "Doctor & clinic" page.
class ClinicScreen extends BaseScreenView<ClinicController> {
  const ClinicScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Doctor & clinic'.tr),
      body: GetBuilder<ClinicController>(
        id: ClinicController.contentId,
        builder: (c) {
          final doctor = c.doctor;
          if (c.loading) return const AppLoading();
          if (doctor == null) {
            return Center(
              child: AppEmptyState(
                title: 'Could not load the clinic'.tr,
                message: 'Check your internet connection and try again.'.tr,
                actionLabel: 'Try again'.tr,
                onAction: c.load,
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _DoctorHero(doctor: doctor, tags: c.specializations),
              if (doctor.consultationFee != null) ...[
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSectionTitle('Fees'.tr),
                      const SizedBox(height: 4),
                      AppKeyValueRow(
                        'Consultation'.tr,
                        formatRupees(doctor.consultationFee!),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _ClinicCard(controller: c, doctor: doctor),
            ],
          );
        },
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          'Book appointment'.tr,
          onPressed: controller.onBookTap,
        ),
      ),
    );
  }
}

class _DoctorHero extends StatelessWidget {
  final User doctor;
  final List<String> tags;

  const _DoctorHero({required this.doctor, required this.tags});

  @override
  Widget build(BuildContext context) {
    final line = [
      doctor.qualifications,
      if (doctor.yearsOfExperience != null)
        '@years years'.trParams({'years': '${doctor.yearsOfExperience}'}),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    return AppHeroCard(
      radius: 26,
      padding: const EdgeInsets.all(18),
      showRing: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(
                name: doctor.fullName ?? '',
                imageUrl: doctor.avatarUrl,
                size: 88,
                radius: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatDoctorName(doctor.fullName),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (line.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        line,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.tint,
                        ),
                      ),
                    ],
                    if (doctor.title?.trim().isNotEmpty ?? false) ...[
                      const SizedBox(height: 4),
                      Text(
                        doctor.title!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onPrimarySoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ClinicCard extends StatelessWidget {
  final ClinicController controller;
  final User doctor;

  const _ClinicCard({required this.controller, required this.doctor});

  @override
  Widget build(BuildContext context) {
    bool has(String? s) => s != null && s.trim().isNotEmpty;
    final actions = [
      if (has(doctor.phone)) (AppIcons.phone, 'Call'.tr, controller.onCallTap),
      (AppIcons.chat, 'Chat'.tr, controller.onMessageTap),
      if (has(doctor.clinicAddress))
        (AppIcons.pin, 'Map'.tr, controller.onMapTap),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(
            has(doctor.clinicName) ? doctor.clinicName! : 'Clinic'.tr,
          ),
          const SizedBox(height: 10),
          if (has(doctor.clinicAddress))
            _InfoLine(icon: AppIcons.pin, text: doctor.clinicAddress!),
          _InfoLine(
            icon: AppIcons.clock,
            text: controller.hours.isEmpty
                ? 'Opening hours are not set yet'.tr
                : controller.hours.join('\n'),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final (index, (icon, label, onTap)) in actions.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label,
                    height: 44,
                    icon: icon,
                    style: AppButtonStyle.tint,
                    onPressed: onTap,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final AppIcons icon;
  final String text;

  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
