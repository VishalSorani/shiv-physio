import 'package:get/get.dart';

import '/data/models/user.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_controller.dart';

class AddEditPatientBinding extends Bindings {
  final User? patient;

  AddEditPatientBinding({this.patient});

  @override
  void dependencies() {
    Get.put<AddEditPatientController>(
      AddEditPatientController(
        Get.find<PatientsRepository>(),
        existingPatient: patient,
      ),
    );
  }
}
