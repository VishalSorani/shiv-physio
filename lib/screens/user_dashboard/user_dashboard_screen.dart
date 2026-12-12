import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/user_dashboard/appointments/appointments_screen.dart';
import '/screens/user_dashboard/content/content_screen.dart';
import '/screens/user_dashboard/exercises/exercises_screen.dart';
import '/screens/user_dashboard/home/home_screen.dart';
import '/screens/user_dashboard/profile/profile_screen.dart';
import '/screens/user_dashboard/user_dashboard_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';

class UserDashboardScreen extends BaseScreenView<UserDashboardController> {
  const UserDashboardScreen({super.key});

  static const String userDashboardScreen = '/user-dashboard';

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<UserDashboardController>(
      id: UserDashboardController.contentId,
      builder: (controller) {
        final tab = controller.currentTabIndex;
        final isFeed = tab == UserDashboardController.feedTabIndex;
        return PopScope(
          // Back on another tab goes to Home first
          canPop: tab == UserDashboardController.homeTabIndex,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              controller.onBottomNavTap(UserDashboardController.homeTabIndex);
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: isFeed
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: isFeed ? AppColors.mediaDark : AppColors.canvas,
              body: Stack(
                children: [
                  Positioned.fill(
                    child: switch (tab) {
                      UserDashboardController.appointmentsTabIndex =>
                        const AppointmentsScreen(),
                      UserDashboardController.feedTabIndex =>
                        const ContentScreen(),
                      UserDashboardController.exercisesTabIndex =>
                        const ExercisesScreen(),
                      UserDashboardController.profileTabIndex =>
                        const ProfileScreen(),
                      _ => const HomeScreen(),
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: GetBuilder<UserDashboardController>(
                      id: UserDashboardController.bottomNavId,
                      builder: (controller) => AppBottomNavBar(
                        currentIndex: controller.currentTabIndex,
                        items: UserDashboardController.bottomNavItems,
                        onTap: controller.onBottomNavTap,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
