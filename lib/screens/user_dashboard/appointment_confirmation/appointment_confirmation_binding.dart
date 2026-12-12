import 'package:get/get.dart';

import '/data/models/appointment.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/user_dashboard/appointment_confirmation/appointment_confirmation_controller.dart';

class AppointmentConfirmationBinding extends Bindings {
  @override
  void dependencies() {
    final appointment = Get.arguments as Appointment;
    Get.lazyPut<AppointmentConfirmationController>(
      () => AppointmentConfirmationController(
        Get.find<AppointmentsRepository>(),
        appointment,
      ),
    );
  }
}
