import 'package:get/get.dart';

import '/data/modules/appointments_repository.dart';
import '/data/modules/patients_repository.dart';
import '/screens/user_dashboard/history/treatment_history_controller.dart';

class TreatmentHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TreatmentHistoryController>(
      () => TreatmentHistoryController(
        Get.find<PatientsRepository>(),
        Get.find<AppointmentsRepository>(),
      ),
    );
  }
}
