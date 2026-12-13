import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/pose_coach/coach_try_screen.dart';
import '/screens/doctor_dashboard/more/more_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';

class DoctorMoreScreen extends BaseScreenView<DoctorMoreController> {
  const DoctorMoreScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<DoctorMoreController>(
      id: DoctorMoreController.contentId,
      builder: (c) => Column(
        children: [
          AppPageHeader(title: 'More'.tr, showBack: false),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                AppBottomNavBar.clearance(context),
              ),
              children: [
                _ClinicCard(controller: c),
                const SizedBox(height: 10),
                AppMenuRow(
                  icon: AppIcons.pin,
                  title: 'Clinic profile'.tr,
                  subtitle: 'Name, address, phone'.tr,
                  onTap: c.onClinicProfileTap,
                ),
                AppMenuRow(
                  icon: AppIcons.person,
                  title: 'Doctor profile'.tr,
                  subtitle: 'Photo, qualifications, fee'.tr,
                  onTap: c.onDoctorProfileTap,
                ),
                AppMenuRow(
                  icon: AppIcons.calendar,
                  title: 'Availability'.tr,
                  subtitle: 'Weekly hours, slot rules, holidays'.tr,
                  onTap: c.onAvailabilityTap,
                ),
                AppMenuRow(
                  icon: AppIcons.check,
                  title: 'Attendance'.tr,
                  subtitle: 'Mark who came, by calendar'.tr,
                  onTap: c.onAttendanceTap,
                ),
                AppMenuRow(
                  icon: AppIcons.camera,
                  title: 'Camera exercise coach'.tr,
                  subtitle: 'Try each exercise before giving it'.tr,
                  onTap: CoachTryScreen.open,
                ),
                AppMenuRow(
                  icon: AppIcons.chat,
                  title: 'Messages'.tr,
                  subtitle: 'Chats with patients'.tr,
                  onTap: c.onMessagesTap,
                ),
                AppMenuRow(
                  icon: AppIcons.bell,
                  title: 'Notifications'.tr,
                  subtitle: 'Booking requests and cancellations'.tr,
                  onTap: c.onNotificationsTap,
                ),
                const AppLanguageRow(),
                AppMenuRow(
                  icon: AppIcons.shield,
                  title: 'Privacy policy'.tr,
                  onTap: c.onPrivacyTap,
                ),
                const SizedBox(height: 10),
                AppButton(
                  'Sign out'.tr,
                  height: 46,
                  icon: AppIcons.signOut,
                  style: AppButtonStyle.outline,
                  onPressed: c.onSignOutTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClinicCard extends StatelessWidget {
  final DoctorMoreController controller;

  const _ClinicCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final doctor = controller.doctor;
    final clinic = doctor?.clinicName?.trim() ?? '';
    final name = doctor?.fullName?.trim() ?? '';
    final email = doctor?.email?.trim() ?? '';
    const detail = TextStyle(fontSize: 12.5, color: AppColors.tint);
    return AppHeroCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Image.asset('assets/images/applogo.png'),
                ),
                const SizedBox(height: 12),
                Text(
                  clinic.isEmpty ? 'Shiv Physiotherapy Clinic'.tr : clinic,
                  style: const TextStyle(
                    fontSize: 19,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                if (name.isNotEmpty)
                  Text(
                    'Signed in as @name'.trParams({
                      'name': formatDoctorName(name),
                    }),
                    style: detail,
                  ),
                if (email.isNotEmpty) Text(email, style: detail),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
