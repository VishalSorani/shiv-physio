import 'package:get/get.dart';

import '/data/modules/appointments_repository.dart';
import '/screens/doctor_dashboard/appointments/appointments_binding.dart';
import '/screens/doctor_dashboard/content/content_binding.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/home/home_binding.dart';
import '/screens/doctor_dashboard/more/more_binding.dart';
import '/screens/doctor_dashboard/patients/patients_binding.dart';

class DoctorDashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Bind all child screen bindings first
    DoctorAppointmentsBinding().dependencies();
    DoctorHomeBinding().dependencies();
    PatientManagementBinding().dependencies();
    ContentManagementBinding().dependencies();
    DoctorMoreBinding().dependencies();

    // Bind the main dashboard controller
    Get.lazyPut<DoctorDashboardController>(
      () => DoctorDashboardController(Get.find<AppointmentsRepository>()),
    );
  }
}
