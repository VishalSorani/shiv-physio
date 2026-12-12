import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/doctor_dashboard/appointments/appointments_screen.dart';
import '/screens/doctor_dashboard/content/content_screen.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/home/home_screen.dart';
import '/screens/doctor_dashboard/more/more_screen.dart';
import '/screens/doctor_dashboard/patients/patients_screen.dart';
import '/widgets/app_bottom_nav_bar.dart';

class DoctorDashboardScreen extends BaseScreenView<DoctorDashboardController> {
  const DoctorDashboardScreen({super.key});

  static const String doctorDashboardScreen = '/doctor-dashboard';

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<DoctorDashboardController>(
      id: DoctorDashboardController.contentId,
      builder: (dashboard) => PopScope(
        // Back on another tab goes to the dashboard first
        canPop:
            dashboard.currentTabIndex == DoctorDashboardController.homeTabIndex,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            dashboard.onBottomNavTap(DoctorDashboardController.homeTabIndex);
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: GetBuilder<DoctorDashboardController>(
                    id: DoctorDashboardController.contentId,
                    builder: (controller) =>
                        switch (controller.currentTabIndex) {
                          DoctorDashboardController.appointmentsTabIndex =>
                            const DoctorAppointmentsScreen(),
                          DoctorDashboardController.patientsTabIndex =>
                            const PatientManagementScreen(),
                          DoctorDashboardController.contentTabIndex =>
                            const ContentManagementScreen(),
                          DoctorDashboardController.moreTabIndex =>
                            const DoctorMoreScreen(),
                          _ => const DoctorHomeScreen(),
                        },
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: GetBuilder<DoctorDashboardController>(
                    id: DoctorDashboardController.bottomNavId,
                    builder: (controller) => AppBottomNavBar(
                      currentIndex: controller.currentTabIndex,
                      items: DoctorDashboardController.bottomNavItems,
                      onTap: controller.onBottomNavTap,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
