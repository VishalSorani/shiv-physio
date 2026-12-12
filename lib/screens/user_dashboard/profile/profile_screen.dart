import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/user_dashboard/profile/profile_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';

/// "Profile" tab of the patient app.
class ProfileScreen extends BaseScreenView<ProfileController> {
  const ProfileScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<ProfileController>(
      id: ProfileController.contentId,
      builder: (c) => Column(
        children: [
          AppPageHeader(title: 'Profile'.tr, showBack: false),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                AppBottomNavBar.clearance(context),
              ),
              children: [
                _AccountRow(controller: c),
                const SizedBox(height: 14),
                AppMenuRow(
                  icon: AppIcons.person,
                  title: 'Personal details'.tr,
                  subtitle: 'Name, mobile, age, address'.tr,
                  onTap: c.onPersonalDetailsTap,
                ),
                AppMenuRow(
                  icon: AppIcons.document,
                  title: 'My documents'.tr,
                  subtitle: 'Reports and images from your doctor'.tr,
                  onTap: c.onDocumentsTap,
                ),
                AppMenuRow(
                  icon: AppIcons.receipt,
                  title: 'Bills'.tr,
                  onTap: c.onBillsTap,
                ),
                AppMenuRow(
                  icon: AppIcons.bookmark,
                  title: 'Saved posts'.tr,
                  onTap: c.onSavedPostsTap,
                ),
                AppMenuRow(
                  icon: AppIcons.chat,
                  title: 'Messages'.tr,
                  onTap: c.onMessagesTap,
                ),
                AppMenuRow(
                  icon: AppIcons.bell,
                  title: 'Notifications'.tr,
                  onTap: c.onNotificationsTap,
                ),
                AppMenuRow(
                  icon: AppIcons.help,
                  title: 'Help and contact clinic'.tr,
                  onTap: c.onClinicTap,
                ),
                const AppLanguageRow(),
                AppMenuRow(
                  icon: AppIcons.shield,
                  title: 'Privacy policy'.tr,
                  onTap: c.onPrivacyTap,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        'Sign out'.tr,
                        height: 46,
                        style: AppButtonStyle.outline,
                        icon: AppIcons.signOut,
                        onPressed: c.onSignOutTap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        'Delete account'.tr,
                        height: 46,
                        style: AppButtonStyle.danger,
                        onPressed: c.onDeleteAccountTap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final ProfileController controller;

  const _AccountRow({required this.controller});

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    const detail = TextStyle(fontSize: 13, color: AppColors.muted);
    return Row(
      children: [
        AppAvatar(
          name: user?.fullName ?? '',
          imageUrl: user?.avatarUrl,
          size: 64,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.fullName ?? 'Patient'.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (user?.email?.isNotEmpty ?? false)
                Text(
                  user!.email!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: detail,
                ),
              if (user?.phone?.isNotEmpty ?? false)
                Text(user!.phone!, style: detail),
            ],
          ),
        ),
      ],
    );
  }
}
