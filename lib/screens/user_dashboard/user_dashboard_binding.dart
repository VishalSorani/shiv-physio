import 'package:get/get.dart';

import '/screens/user_dashboard/appointments/appointments_binding.dart';
import '/screens/user_dashboard/content/content_binding.dart';
import '/screens/user_dashboard/exercises/exercises_binding.dart';
import '/screens/user_dashboard/home/home_binding.dart';
import '/screens/user_dashboard/profile/profile_binding.dart';
import '/screens/user_dashboard/user_dashboard_controller.dart';

class UserDashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Bind all child screen bindings first
    HomeBinding().dependencies();
    AppointmentsBinding().dependencies();
    ContentBinding().dependencies();
    ExercisesBinding().dependencies();
    ProfileBinding().dependencies();

    // Bind the main dashboard controller
    Get.lazyPut<UserDashboardController>(() => UserDashboardController());
  }
}
