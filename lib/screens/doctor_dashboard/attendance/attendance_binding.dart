import 'package:get/get.dart';

import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/attendance/attendance_controller.dart';

class AttendanceBinding extends Bindings {
  /// Shows only this patient.
  final User? patient;

  AttendanceBinding({this.patient});

  @override
  void dependencies() {
    Get.put<AttendanceController>(
      AttendanceController(
        Get.find<AppointmentsRepository>(),
        Get.find<AvailabilityRepository>(),
        patient: patient,
      ),
    );
  }
}
