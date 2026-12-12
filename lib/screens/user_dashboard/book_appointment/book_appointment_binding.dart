import 'package:get/get.dart';

import '/data/modules/appointments_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/book_appointment/book_appointment_controller.dart';

class BookAppointmentBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BookAppointmentController>(
      () => BookAppointmentController(
        Get.find<AppointmentsRepository>(),
        Get.find<StorageService>(),
      ),
    );
  }
}
