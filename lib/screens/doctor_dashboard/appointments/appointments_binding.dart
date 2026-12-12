import 'package:get/get.dart';

import '/data/modules/appointments_repository.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/appointments/appointments_controller.dart';

class DoctorAppointmentsBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<DoctorAppointmentsController>(
      DoctorAppointmentsController(
        Get.find<AppointmentsRepository>(),
        Get.find<AvailabilityRepository>(),
      ),
    );
  }
}
