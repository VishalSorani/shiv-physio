import 'package:get/get.dart';

import '../../../data/models/user.dart' as app_models;
import '../../../data/modules/patients_repository.dart';
import '../../../data/service/storage_service.dart';
import 'bill_report_controller.dart';

class BillReportBinding extends Bindings {
  /// Pre-fill the form with this patient (e.g. opened from Patient Details)
  final app_models.User? patient;

  BillReportBinding({this.patient});

  @override
  void dependencies() {
    Get.lazyPut<BillReportController>(
      () => BillReportController(
        Get.find<PatientsRepository>(),
        Get.find<StorageService>(),
        initialPatient: patient,
      ),
    );
  }
}
