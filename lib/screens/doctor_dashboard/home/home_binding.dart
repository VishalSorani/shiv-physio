import 'package:get/get.dart';

import '/data/modules/appointments_repository.dart';
import '/data/modules/bills_repository.dart';
import '/data/modules/notification_repository.dart';
import '/data/modules/patients_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/home/home_controller.dart';

class DoctorHomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<DoctorHomeController>(
      DoctorHomeController(
        Get.find<StorageService>(),
        Get.find<AppointmentsRepository>(),
        Get.find<BillsRepository>(),
        Get.find<PatientsRepository>(),
        Get.find<NotificationRepository>(),
      ),
    );
  }
}
